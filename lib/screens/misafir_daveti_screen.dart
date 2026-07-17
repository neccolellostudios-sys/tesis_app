import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../models/misafir_daveti.dart';
import '../services/supabase_service.dart';
import '../services/role_guard.dart';
import '../services/user_session.dart';

class DavetNotu {
  final String? giris;
  final String? cikis;
  final String kullaniciNotu;

  const DavetNotu({this.giris, this.cikis, required this.kullaniciNotu});

  bool get saatli => giris != null && cikis != null;
  String get saatAraligi => saatli ? '$giris - $cikis' : 'Tüm gün';
}

class MisafirDavetiHelpers {
  MisafirDavetiHelpers._();

  static final RegExp _notDeseni = RegExp(
    r'^\[Saat:\s*(\d{2}:\d{2})\s*-\s*(\d{2}:\d{2})\]\s*([\s\S]*)$',
  );

  static String turkceKucult(String value) =>
      value.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();

  static DavetNotu notuAyristir(String? notlar) {
    final ham = notlar ?? '';
    final eslesme = _notDeseni.firstMatch(ham);
    if (eslesme == null) return DavetNotu(kullaniciNotu: ham);
    return DavetNotu(
      giris: eslesme.group(1),
      cikis: eslesme.group(2),
      kullaniciNotu: eslesme.group(3) ?? '',
    );
  }

  static String notuYapilandir(TimeOfDay giris, TimeOfDay cikis, String not) =>
      '[Saat: ${saatiYaz(giris)} - ${saatiYaz(cikis)}] ${not.trim()}';

  static bool saatAraligiGecerli(TimeOfDay giris, TimeOfDay cikis) =>
      giris.hour * 60 + giris.minute < cikis.hour * 60 + cikis.minute;

  static String saatiYaz(TimeOfDay saat) =>
      '${saat.hour.toString().padLeft(2, '0')}:${saat.minute.toString().padLeft(2, '0')}';

  static bool aramaylaEslesir(MisafirDaveti davet, String sorgu) {
    final aranan = turkceKucult(sorgu.trim());
    if (aranan.isEmpty) return true;
    final not = notuAyristir(davet.not).kullaniciNotu;
    return [davet.misafirAd, davet.misafirSoyad, davet.plaka, not]
        .any((alan) => turkceKucult(alan).contains(aranan));
  }

  static String paylasimMetni(MisafirDaveti davet, String tarih) {
    final saat = notuAyristir(davet.not).saatAraligi;
    return 'Tesis Giriş Davetiyeniz\n'
        'Misafir: ${davet.misafirAdSoyad}\n'
        'Plaka: ${davet.plaka}\n'
        'Tarih: $tarih $saat\n'
        'Davetiye Kodu: ${davet.id}\n\n'
        'https://api.qrserver.com/v1/create-qr-code/?size=300x300&data=${davet.id}';
  }
}

class MisafirDavetiScreen extends StatefulWidget {
  const MisafirDavetiScreen({super.key});

  @override
  State<MisafirDavetiScreen> createState() => _MisafirDavetiScreenState();
}

class _MisafirDavetiScreenState extends State<MisafirDavetiScreen>
    with RoleGuardMixin<MisafirDavetiScreen> {
  @override
  Set<UserRole> get allowedRoles => const {UserRole.uye};

  final SupabaseService _supabaseService = SupabaseService();
  final _formKey = GlobalKey<FormState>();
  final _adController = TextEditingController();
  final _soyadController = TextEditingController();
  final _plakaController = TextEditingController();
  final _notController = TextEditingController();
  final _aramaController = TextEditingController();

  DateTime? _gelisTarihi;
  TimeOfDay? _girisSaati;
  TimeOfDay? _cikisSaati;
  String _filtre = 'hepsi';
  bool _kaydediliyor = false;

  List<MisafirDaveti> _davetler = [];
  bool _isLoading = true;

  static const primaryColor = Color(0xFF1E293B);
  static const accentColor = Color(0xFF6366F1);

  @override
  void initState() {
    super.initState();
    if (allowedRoles.contains(UserSession.role) &&
        UserSession.isAuthenticated) {
      _davetleriYukle();
    }
  }

  @override
  void dispose() {
    _adController.dispose();
    _soyadController.dispose();
    _plakaController.dispose();
    _notController.dispose();
    _aramaController.dispose();
    super.dispose();
  }

  Future<void> _davetleriYukle() async {
    setState(() => _isLoading = true);
    try {
      final davetler = await _supabaseService.davetlerimiGetir();
      if (!mounted) return;
      setState(() => _davetler = davetler);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Davetler yüklenirken hata oluştu: $e'),
            backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _tarihSec() async {
    final secilen = await showDatePicker(
      context: context,
      initialDate: _gelisTarihi ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (secilen != null) {
      setState(() => _gelisTarihi = secilen);
    }
  }

  Future<void> _saatSec({required bool giris}) async {
    final secilen = await showTimePicker(
      context: context,
      initialTime: giris
          ? (_girisSaati ?? const TimeOfDay(hour: 9, minute: 0))
          : (_cikisSaati ?? const TimeOfDay(hour: 18, minute: 0)),
    );
    if (secilen != null) {
      setState(() => giris ? _girisSaati = secilen : _cikisSaati = secilen);
    }
  }

  Future<void> _davetOlustur() async {
    if (!_formKey.currentState!.validate()) return;
    if (_gelisTarihi == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Lütfen ziyaret tarihi seçin.'),
            backgroundColor: Colors.redAccent),
      );
      return;
    }
    
    final saatlerGirildi = _girisSaati != null && _cikisSaati != null;
    if ((_girisSaati != null || _cikisSaati != null) && !saatlerGirildi) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Lütfen giriş ve çıkış saatlerinin her ikisini de seçin veya boş bırakın.'),
        backgroundColor: Colors.redAccent,
      ));
      return;
    }

    if (saatlerGirildi) {
      if (!MisafirDavetiHelpers.saatAraligiGecerli(_girisSaati!, _cikisSaati!)) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Giriş saati çıkış saatinden önce olmalıdır.'),
          backgroundColor: Colors.redAccent,
        ));
        return;
      }
    }

    setState(() => _kaydediliyor = true);

    try {
      final davet = await _supabaseService.davetOlustur(
        misafirAd: _adController.text.trim(),
        misafirSoyad: _soyadController.text.trim(),
        plaka: _plakaController.text.trim(),
        gelisTarihi: _gelisTarihi!,
        notlar: saatlerGirildi
            ? MisafirDavetiHelpers.notuYapilandir(
                _girisSaati!,
                _cikisSaati!,
                _notController.text,
              )
            : _notController.text.trim(),
      );

      if (!mounted) return;

      _adController.clear();
      _soyadController.clear();
      _plakaController.clear();
      _notController.clear();
      setState(() {
        _gelisTarihi = null;
        _girisSaati = null;
        _cikisSaati = null;
      });

      await _davetleriYukle();
      if (!mounted) return;

      _qrGoster(davet);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Davet oluşturulurken hata oluştu: $e'),
            backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  Future<void> _iptalEt(MisafirDaveti davet) async {
    try {
      await _supabaseService.davetIptalEt(davet.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('${davet.misafirAdSoyad} daveti iptal edildi.'),
            backgroundColor: Colors.blueGrey),
      );
      _davetleriYukle();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('İptal edilirken hata oluştu: $e'),
            backgroundColor: Colors.redAccent),
      );
    }
  }

  void _qrGoster(MisafirDaveti davet) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(davet.misafirAdSoyad, textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE2E8F0)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: QrImageView(
                data: davet.id,
                size: 220,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Bu QR kodu misafirinize iletin, vale girişte okutulacak.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () => SharePlus.instance.share(ShareParams(
              text: MisafirDavetiHelpers.paylasimMetni(
                davet,
                _formatTarih(davet.gelisTarihi),
              ),
            )),
            icon: const Icon(Icons.share),
            label: const Text('Paylaş'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kapat'),
          ),
        ],
      ),
    );
  }

  ({Color renk, String metin}) _durumBilgisi(String? durum) {
    switch (durum) {
      case 'geldi':
        return (renk: Colors.green, metin: 'Geldi');
      case 'iptal':
        return (renk: Colors.grey, metin: 'İptal Edildi');
      default:
        return (renk: accentColor, metin: 'Bekliyor');
    }
  }

  String _formatTarih(String? isoTarih) {
    if (isoTarih == null) return '-';
    try {
      final dt = DateTime.parse(isoTarih);
      final day = dt.day.toString().padLeft(2, '0');
      final month = dt.month.toString().padLeft(2, '0');
      return '$day.$month.${dt.year}';
    } catch (_) {
      return isoTarih;
    }
  }

  List<MisafirDaveti> get _gorunenDavetler => _davetler.where((davet) {
        final durum = davet.durum ?? 'bekliyor';
        return (_filtre == 'hepsi' || durum == _filtre) &&
            MisafirDavetiHelpers.aramaylaEslesir(davet, _aramaController.text);
      }).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Misafir Daveti',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _davetleriYukle,
        child: ListView(
          padding: const EdgeInsets.all(20.0),
          children: [
            _buildDavetFormu(),
            const SizedBox(height: 24),
            const Text('Davetlerim',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryColor)),
            const SizedBox(height: 12),
            TextField(
              key: const Key('invitation-search'),
              controller: _aramaController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Ad, soyad, plaka veya not ara',
                prefixIcon: const Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: const {
                  'hepsi': 'Hepsi',
                  'bekliyor': 'Bekliyor',
                  'geldi': 'Geldi',
                  'iptal': 'İptal',
                }
                    .entries
                    .map((entry) => Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text(entry.value),
                            selected: _filtre == entry.key,
                            onSelected: (_) => setState(() => _filtre = entry.key),
                          ),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_gorunenDavetler.isEmpty)
              _buildBosListe()
            else
              ..._gorunenDavetler.map(_buildDavetKarti),
          ],
        ),
      ),
    );
  }

  Widget _buildDavetFormu() {
    return Card(
      elevation: 4,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Yeni Davet Oluştur',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: primaryColor)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _adController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: 'Misafir Adı',
                        prefixIcon: const Icon(Icons.person_outline),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                              ? 'Zorunlu'
                              : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _soyadController,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: 'Misafir Soyadı',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                              ? 'Zorunlu'
                              : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildSaatAlani(true)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildSaatAlani(false)),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _plakaController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Plaka',
                  hintText: 'Örn: 34-ABC-123',
                  prefixIcon: const Icon(Icons.credit_card_outlined),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) =>
                    (value == null || value.trim().isEmpty) ? 'Zorunlu' : null,
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _tarihSec,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Ziyaret Tarihi',
                    prefixIcon: const Icon(Icons.calendar_today_outlined),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(_gelisTarihi == null
                      ? 'Tarih seçin'
                      : _formatTarih(_gelisTarihi!.toIso8601String())),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Not (Opsiyonel)',
                  prefixIcon: const Icon(Icons.notes),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _kaydediliyor ? null : _davetOlustur,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _kaydediliyor
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white)),
                      )
                    : const Text('Davet Oluştur',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSaatAlani(bool giris) {
    final saat = giris ? _girisSaati : _cikisSaati;
    return InkWell(
      key: Key(giris ? 'start-time' : 'end-time'),
      onTap: () => _saatSec(giris: giris),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: giris ? 'Giriş Saati' : 'Çıkış Saati',
          prefixIcon: const Icon(Icons.access_time),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(
            saat == null ? 'Saat seçin' : MisafirDavetiHelpers.saatiYaz(saat)),
      ),
    );
  }

  Widget _buildBosListe() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Text('Henüz bir davetiniz yok.',
            style: TextStyle(color: Colors.grey)),
      ),
    );
  }

  Widget _buildDavetKarti(MisafirDaveti davet) {
    final durumBilgisi = _durumBilgisi(davet.durum);
    final bekliyor = davet.durum == null || davet.durum == 'bekliyor';
    final davetNotu = MisafirDavetiHelpers.notuAyristir(davet.not);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    davet.misafirAdSoyad,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryColor),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: durumBilgisi.renk.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    durumBilgisi.metin,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: durumBilgisi.renk),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.credit_card_outlined,
                    size: 14, color: Colors.blueGrey),
                const SizedBox(width: 6),
                Text(davet.plaka,
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF475569))),
                const SizedBox(width: 16),
                const Icon(Icons.calendar_today_outlined,
                    size: 14, color: Colors.blueGrey),
                const SizedBox(width: 6),
                Text(_formatTarih(davet.gelisTarihi),
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF475569))),
              ],
            ),
            const SizedBox(height: 8),
            Text(davetNotu.saatAraligi,
                style: const TextStyle(fontSize: 13, color: Color(0xFF475569))),
            if (davetNotu.kullaniciNotu.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(davetNotu.kullaniciNotu,
                  style:
                      const TextStyle(fontSize: 13, color: Color(0xFF475569))),
            ],
            if (bekliyor) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _qrGoster(davet),
                      icon: const Icon(Icons.qr_code, size: 16),
                      label: const Text('QR Kodu Göster'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: accentColor,
                        side: const BorderSide(color: accentColor),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _iptalEt(davet),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('İptal Et'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: const BorderSide(color: Colors.redAccent),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
