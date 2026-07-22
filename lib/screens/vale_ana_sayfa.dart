import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../services/role_guard.dart';
import '../services/user_session.dart';
import 'vale_gecmis_screen.dart';
import 'qr_tara_screen.dart';
import '../services/guest_invitation_validator.dart';
import '../services/qr_verification_helper.dart';

class ValeAnaSayfa extends StatefulWidget {
  const ValeAnaSayfa({super.key});

  @override
  State<ValeAnaSayfa> createState() => _ValeAnaSayfaState();
}

class _ValeAnaSayfaState extends State<ValeAnaSayfa>
    with RoleGuardMixin<ValeAnaSayfa> {
  @override
  Set<UserRole> get allowedRoles => const {UserRole.personel, UserRole.danisma};

  final SupabaseService _supabaseService = SupabaseService();
  final TextEditingController _plakaController = TextEditingController();
  final TextEditingController _notlarController = TextEditingController();

  bool _isLoading = false;
  PlakaSorguSonucu? _sorguSonucu;
  bool _girisKaydediliyor = false;

  // QR tarama yalnızca web ve mobil (Android/iOS) platformlarda destekleniyor
  bool get _qrTaramaDestegi =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  // QR kod tarayarak davet sorgulama ve onaylama/red işlemini yapar
  Future<void> _qrIleSorgula() async {
    final kod = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const QrTaraScreen()),
    );

    if (kod == null || !mounted) return;

    setState(() {
      _isLoading = true;
      _sorguSonucu = null;
    });

    try {
      await QrVerificationHelper.verifyAndShowDialog(
        context: context,
        kod: kod,
        supabaseService: _supabaseService,
        onSuccess: () {
          // Giriş işlemi onaylandığında formu temizle veya gerekirse yenile
          setState(() {
            _plakaController.clear();
            _notlarController.clear();
            _sorguSonucu = null;
          });
        },
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Doğrulama esnasında hata oluştu: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Plakayı normalize ederek sorgulama yapar
  Future<void> _sorgula() async {
    final input = _plakaController.text.trim();
    if (input.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen bir plaka girin.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _sorguSonucu = null;
    });

    final sonuc = await _supabaseService.plakaSorgula(input);

    setState(() {
      _sorguSonucu = sonuc;
      _isLoading = false;
    });
  }

  // Araç giriş kaydı oluşturur
  Future<void> _girisKaydet() async {
    if (_sorguSonucu == null) return;

    setState(() {
      _girisKaydediliyor = true;
    });

    try {
      await _supabaseService.girisKaydet(
        plaka: _sorguSonucu!.normalizedPlaka,
        kayitTipi: _sorguSonucu!.kayitTipi,
        notlar: _notlarController.text.trim().isEmpty
            ? null
            : _notlarController.text.trim(),
      );

      if (_sorguSonucu!.misafirDaveti != null) {
        await _supabaseService.davetDurumGuncelle(
            _sorguSonucu!.misafirDaveti!.id, 'geldi');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${_sorguSonucu!.normalizedPlaka} plakalı araç giriş kaydı başarıyla oluşturuldu.'),
          backgroundColor: Colors.green,
        ),
      );

      // Başarılı işlem sonrası formu temizle
      setState(() {
        _plakaController.clear();
        _notlarController.clear();
        _sorguSonucu = null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kayıt oluşturulurken bir hata oluştu: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      setState(() {
        _girisKaydediliyor = false;
      });
    }
  }

  @override
  void dispose() {
    _plakaController.dispose();
    _notlarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Premium HSL tonlu renkler
    const primaryColor = Color(0xFF1E293B); // Koyu Slate Mavi
    const accentColor = Color(0xFF6366F1); // Indigo Moru
    const cardBgColor = Colors.white;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Çok açık gri/mavi arka plan
      appBar: AppBar(
        title: const Text(
          'Tesis Vale Sistemi',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            tooltip: 'Vale Geçmişi',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const ValeGecmisScreen()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo veya İkon Alanı (Premium Görünüm)
              const SizedBox(height: 10),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.local_parking,
                    size: 50,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text(
                  'Hızlı Araç Giriş Sorgulama',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ),
              const Center(
                child: Padding(
                  padding: EdgeInsets.only(top: 6.0),
                  child: Text(
                    'Plaka yazarak tesis yetki durumunu kontrol edin',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Plaka Giriş Kartı
              Card(
                elevation: 4,
                shadowColor: Colors.black12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                color: cardBgColor,
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Plaka Giriş Alanı
                      TextField(
                        controller: _plakaController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText: 'Plaka Giriniz',
                          hintText: 'Örn: 34-ABC-123 veya 34 ABC 123',
                          prefixIcon: const Icon(Icons.credit_card_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: accentColor, width: 2),
                          ),
                        ),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                        onSubmitted: (_) => _sorgula(),
                      ),
                      const SizedBox(height: 16),
                      // Sorgulama Butonu
                      ElevatedButton(
                        onPressed: _isLoading ? null : _sorgula,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.search),
                                  SizedBox(width: 8),
                                  Text(
                                    'Plaka Sorgula',
                                    style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                      ),
                      if (_qrTaramaDestegi) ...[
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _isLoading ? null : _qrIleSorgula,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: accentColor,
                            side: const BorderSide(color: accentColor),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.qr_code_scanner),
                              SizedBox(width: 8),
                              Text(
                                'QR Kod Tara',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Sorgu Sonuç Alanı
              if (_sorguSonucu != null) ...[
                _buildSorguSonucuCard(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSorguSonucuCard() {
    final sonuc = _sorguSonucu!;
    Color badgeColor;
    IconData statusIcon;
    String durumMetni;

    switch (sonuc.kayitTipi) {
      case 'Üye':
        badgeColor = Colors.green;
        statusIcon = Icons.verified;
        durumMetni = 'Kayıtlı Üye';
        break;
      case 'Misafir':
        badgeColor = Colors.orange;
        statusIcon = Icons.people_alt;
        durumMetni = 'Kayıtlı Misafir';
        break;
      case 'Davetli':
        badgeColor = Colors.indigo;
        statusIcon = Icons.mail;
        durumMetni = 'Ziyaret Daveti Var';
        break;
      default:
        badgeColor = Colors.grey;
        statusIcon = Icons.warning_amber_rounded;
        durumMetni = 'Tanımsız Araç';
    }

    return Card(
      elevation: 6,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: badgeColor.withValues(alpha: 0.5), width: 1.5),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Üst Durum Çubuğu
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(statusIcon, color: badgeColor, size: 28),
                    const SizedBox(width: 8),
                    Text(
                      durumMetni,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    sonuc.normalizedPlaka,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 30),

            // Araç Detayları
            const Text(
              'Araç Sahibi / Sorumlusu:',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(
              sonuc.isim,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 20),

            // Not Ekleme Alanı
            TextField(
              controller: _notlarController,
              decoration: InputDecoration(
                labelText: 'Vale Notu (Opsiyonel)',
                hintText: 'Hasar durumu, park yeri vb. notlar...',
                prefixIcon: const Icon(Icons.notes),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 20),

            // Giriş Kaydı Oluştur Butonu
            ElevatedButton(
              onPressed: _girisKaydediliyor ? null : _girisKaydet,
              style: ElevatedButton.styleFrom(
                backgroundColor: badgeColor == Colors.grey
                    ? const Color(0xFF475569)
                    : badgeColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 3,
              ),
              child: _girisKaydediliyor
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.login),
                        const SizedBox(width: 8),
                        Text(
                          badgeColor == Colors.grey
                              ? 'Tanımsız Girişi Kaydet'
                              : 'Araç Girişini Onayla & Kaydet',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
