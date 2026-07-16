import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/uye.dart';
import '../models/misafir.dart';
import '../models/misafir_daveti.dart';
import '../models/vale_kayit.dart';
import 'guest_invitation_validator.dart';

class PlakaSorguSonucu {
  final Uye? uye;
  final Misafir? misafir;
  final MisafirDaveti? misafirDaveti;
  final String normalizedPlaka;

  PlakaSorguSonucu({
    this.uye,
    this.misafir,
    this.misafirDaveti,
    required this.normalizedPlaka,
  });

  bool get isFound => uye != null || misafir != null || misafirDaveti != null;

  String get kayitTipi {
    if (uye != null) return 'Üye';
    if (misafir != null) return 'Misafir';
    if (misafirDaveti != null) return 'Davetli';
    return 'Tanımsız';
  }

  String get isim {
    if (uye != null) return uye!.adSoyad;
    if (misafir != null) return misafir!.adSoyad;
    if (misafirDaveti != null) return misafirDaveti!.misafirAdSoyad;
    return 'Tanımlanmamış Araç';
  }
}

class SupabaseService {
  SupabaseClient get _client => Supabase.instance.client;

  // Plaka Normalizasyonu: büyük harfe çevir, boşlukları ve tireleri temizle
  String normalizePlaka(String plaka) {
    return plaka.toUpperCase().replaceAll(RegExp(r'[\s\-]'), '').trim();
  }

  // Uyeler, Misafirler ve Misafir Davetleri tablolarında eş zamanlı sorgu yapar
  Future<PlakaSorguSonucu> plakaSorgula(String plaka) async {
    final String normalized = normalizePlaka(plaka);

    if (normalized.isEmpty) {
      return PlakaSorguSonucu(normalizedPlaka: '');
    }

    // Her sorguyu kendi içinde hata yakalayacak şekilde çalıştırıyoruz.
    // Böylece tablolardan birinde sütun veya erişim hatası olursa diğer aramalar kesilmez.
    final results = await Future.wait([
      _client
          .from('uyeler')
          .select()
          .eq('plate', normalized)
          .maybeSingle()
          .catchError((e) {
        debugPrint('uyeler tablosu sorgulama hatası: $e');
        return null;
      }),
      _client
          .from('misafirler')
          .select()
          .eq('arac_plaka', normalized)
          .maybeSingle()
          .catchError((e) {
        debugPrint('misafirler tablosu sorgulama hatası: $e');
        return null;
      }),
      _client
          .from('misafir_davetleri')
          .select()
          .eq('plaka', normalized)
          .maybeSingle()
          .catchError((e) {
        debugPrint('misafir_davetleri tablosu sorgulama hatası: $e');
        return null;
      }),
    ]);

    final uyeJson = results[0];
    final misafirJson = results[1];
    final davetJson = results[2];

    return PlakaSorguSonucu(
      uye: uyeJson != null ? Uye.fromJson(uyeJson) : null,
      misafir: misafirJson != null ? Misafir.fromJson(misafirJson) : null,
      misafirDaveti:
          davetJson != null ? MisafirDaveti.fromJson(davetJson) : null,
      normalizedPlaka: normalized,
    );
  }

  // Arayüzdeki Türkçe/Görsel kayıt tipini DB check constraint değerlerine dönüştürür
  String _mapKayitTipiToDb(String displayType) {
    switch (displayType) {
      case 'Üye':
        return 'uye';
      case 'Misafir':
        return 'misafir';
      case 'Davetli':
        return 'davetli';
      default:
        return 'tanimsiz';
    }
  }

  // vale_kayitlari tablosuna giriş kaydı ekler
  Future<void> girisKaydet({
    required String plaka,
    required String kayitTipi,
    String? notlar,
  }) async {
    final normalized = normalizePlaka(plaka);
    final dbKayitTipi = _mapKayitTipiToDb(kayitTipi);

    final data = {
      'plaka': normalized,
      'giris_zamani': DateTime.now().toIso8601String(),
      'cikis_zamani': null,
      'kayit_tipi': dbKayitTipi,
      'notlar': notlar,
    };

    await _client.from('vale_kayitlari').insert(data);
  }

  // vale_kayitlari tablosundaki bir kayda çıkış saati ekler
  Future<void> cikisKaydet(String id) async {
    await _client.from('vale_kayitlari').update({
      'cikis_zamani': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  // Geçmiş vale kayıtlarını getirir (en yeni girişler üstte olacak şekilde)
  Future<List<ValeKayit>> gecmisKayitlariGetir() async {
    final List<dynamic> response = await _client
        .from('vale_kayitlari')
        .select()
        .order('giris_zamani', ascending: false);

    return response.map((json) => ValeKayit.fromJson(json)).toList();
  }

  // --- MISAFIR DAVETI METOTLARI ---

  // Yeni bir misafir daveti oluşturur ve oluşturulan kaydı (id dahil) döner
  Future<MisafirDaveti> davetOlustur({
    required String misafirAd,
    required String misafirSoyad,
    required String plaka,
    required DateTime gelisTarihi,
    String? notlar,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('Davet oluşturmak için giriş yapmış olmalısınız.');
    }

    String? davetEdenAd;
    try {
      final profil = await _client
          .from('kullanicilar')
          .select('ad, soyad')
          .eq('id', user.id)
          .maybeSingle();
      if (profil != null) {
        final ad = profil['ad']?.toString() ?? '';
        final soyad = profil['soyad']?.toString() ?? '';
        davetEdenAd = '$ad $soyad'.trim();
      }
    } catch (e) {
      debugPrint('Kullanıcı profil ad ve soyad sorgulama hatası: $e');
    }

    final data = {
      'misafir_ad': misafirAd,
      'misafir_soyad': misafirSoyad,
      'plaka': normalizePlaka(plaka),
      'gelis_tarihi': gelisTarihi.toIso8601String(),
      'durum': 'bekliyor',
      'davet_eden_uye_id': user.id,
      'davet_eden_id': user.id,
      'davet_eden_ad': davetEdenAd,
      'not': notlar,
    };

    final response =
        await _client.from('misafir_davetleri').insert(data).select().single();
    return MisafirDaveti.fromJson(response);
  }

  // Giriş yapan üyenin oluşturduğu davetleri getirir (en yeni ziyaret tarihi üstte)
  Future<List<MisafirDaveti>> davetlerimiGetir() async {
    final user = currentUser;
    if (user == null) return [];

    final List<dynamic> response = await _client
        .from('misafir_davetleri')
        .select()
        .eq('davet_eden_uye_id', user.id)
        .order('gelis_tarihi', ascending: false);

    return response.map((json) => MisafirDaveti.fromJson(json)).toList();
  }

  // Günün misafir davetlerini getirir (Türkiye yerel bugünkü tarihine göre)
  Future<List<MisafirDaveti>> gununDavetleriniGetir() async {
    final trTime = DateTime.now().toUtc().add(const Duration(hours: 3));
    final bugunStr =
        "${trTime.year}-${trTime.month.toString().padLeft(2, '0')}-${trTime.day.toString().padLeft(2, '0')}";

    final List<dynamic> response = await _client
        .from('misafir_davetleri')
        .select()
        .eq('gelis_tarihi', bugunStr)
        .order('created_at', ascending: false);

    return response.map((json) => MisafirDaveti.fromJson(json)).toList();
  }

  // Bir davetin durumunu günceller (ör. 'bekliyor', 'geldi', 'iptal')
  Future<void> davetDurumGuncelle(String id, String durum) async {
    await _client
        .from('misafir_davetleri')
        .update({'durum': durum}).eq('id', id);
  }

  // Bir daveti iptal eder (durumu 'iptal' yapar)
  Future<void> davetIptalEt(String id) async {
    await davetDurumGuncelle(id, 'iptal');
  }

  // QR koddan okunan davet id'si ile daveti bulur ve PlakaSorguSonucu olarak döner
  Future<PlakaSorguSonucu?> davetIdIleSorgula(String davetId) async {
    final json = await _client
        .from('misafir_davetleri')
        .select()
        .eq('id', davetId)
        .maybeSingle();
    if (json == null) return null;

    final daveti = MisafirDaveti.fromJson(json);
    return PlakaSorguSonucu(
      misafirDaveti: daveti,
      normalizedPlaka: daveti.plaka,
    );
  }

  Future<DavetDogrulamaSonucu> misafirDavetiniDogrula(
    String davetId, {
    DateTime? now,
  }) async {
    final json = await _client
        .from('misafir_davetleri')
        .select()
        .eq('id', davetId.trim())
        .maybeSingle();
    final davet = json == null ? null : MisafirDaveti.fromJson(json);
    return GuestInvitationValidator.validate(davet, now: now);
  }

  // --- KIMLIK DOGRULAMA / AUTH METOTLARI ---

  // Aktif kullanıcı bilgisini döner
  User? get currentUser => _client.auth.currentUser;

  // Kullanıcının oturum açıp açmadığını döner
  bool get isLoggedIn => _client.auth.currentSession != null;

  // E-posta ve şifre ile giriş yapar
  Future<AuthResponse> girisYap({
    required String email,
    required String sifre,
  }) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: sifre,
    );
  }

  // Yeni kullanıcı kaydı oluşturur (Auth + profil tablosu)
  Future<AuthResponse> kayitOl({
    required String email,
    required String sifre,
    required String ad,
    required String soyad,
    required String telefon,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: sifre,
    );

    final user = response.user;
    if (user != null) {
      try {
        await _client.from('kullanicilar').insert({
          'id': user.id,
          'ad': ad,
          'soyad': soyad,
          'telefon': telefon,
          'email': email,
          // Gerçek şifre yalnızca Supabase Auth'ta tutulur; bu kolon
          // NOT NULL olduğu için tablo kısıtı gereği dolduruluyor.
          'sifre_hash': 'supabase_auth_managed',
        });
      } catch (e) {
        // Profil tablosuna yazma başarısız olursa hata fırlatıyoruz.
        debugPrint('kullanicilar tablosuna yazma hatası: $e');
        rethrow;
      }
    }
    return response;
  }

  // Mevcut oturumu kapatır
  Future<void> cikisYap() async {
    await _client.auth.signOut();
  }
}
