import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../services/role_guard.dart';
import '../services/user_session.dart';
import '../models/misafir_daveti.dart';
import 'qr_tara_screen.dart';
import '../services/qr_verification_helper.dart';

class DanismaAnaSayfa extends StatefulWidget {
  const DanismaAnaSayfa({super.key});

  @override
  State<DanismaAnaSayfa> createState() => _DanismaAnaSayfaState();
}

class _DanismaAnaSayfaState extends State<DanismaAnaSayfa>
    with RoleGuardMixin<DanismaAnaSayfa> {
  @override
  Set<UserRole> get allowedRoles => const {UserRole.danisma};

  final SupabaseService _supabaseService = SupabaseService();
  List<MisafirDaveti> _davetler = [];
  bool _isLoading = true;
  bool _isQrLoading = false;

  @override
  void initState() {
    super.initState();
    _loadGununDavetleri();
  }

  Future<void> _loadGununDavetleri() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final davetler = await _supabaseService.gununDavetleriniGetir();
      if (mounted) {
        setState(() {
          _davetler = davetler;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Davet listesi yüklenirken hata oluştu: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _qrIleOkut() async {
    final kod = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const QrTaraScreen()),
    );

    if (kod == null || !mounted) return;

    setState(() {
      _isQrLoading = true;
    });

    try {
      await QrVerificationHelper.verifyAndShowDialog(
        context: context,
        kod: kod,
        supabaseService: _supabaseService,
        onSuccess: _loadGununDavetleri,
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
          _isQrLoading = false;
        });
      }
    }
  }

  Future<void> _cikisYapOnayla() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Çıkış Yap'),
        content: const Text('Oturumu kapatmak istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await _supabaseService.cikisYap();
      UserSession.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E293B); // Slate Navy
    const accentColor = Color(0xFFF59E0B); // Amber
    const cardBgColor = Colors.white;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Tesis Danışma Paneli',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Çıkış Yap',
            onPressed: _cikisYapOnayla,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadGununDavetleri,
        color: accentColor,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Bilgi Banner'ı
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              color: primaryColor.withValues(alpha: 0.05),
              child: const Row(
                children: [
                  Icon(Icons.calendar_today, color: primaryColor, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Bugün Beklenen Misafir Davetleri',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
            ),
            // Liste Alanı
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _davetler.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 80),
                              child: Column(
                                children: [
                                  Icon(Icons.mark_email_read_outlined,
                                      size: 72, color: Colors.blueGrey.withValues(alpha: 0.4)),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Bugün için kayıtlı davet bulunmuyor.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.blueGrey, fontSize: 16),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(20),
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: _davetler.length,
                          itemBuilder: (context, index) {
                            return _buildDavetKarti(_davetler[index], accentColor, cardBgColor);
                          },
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isQrLoading ? null : _qrIleOkut,
        backgroundColor: accentColor,
        foregroundColor: Colors.white,
        icon: _isQrLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : const Icon(Icons.qr_code_scanner),
        label: const Text('QR Kod Okut', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildDavetKarti(MisafirDaveti davet, Color accentColor, Color cardBg) {
    Color badgeColor;
    String durumMetni;

    switch (davet.durum) {
      case 'geldi':
        badgeColor = Colors.green;
        durumMetni = 'Giriş Yaptı';
        break;
      case 'iptal':
        badgeColor = Colors.redAccent;
        durumMetni = 'İptal Edildi';
        break;
      default:
        badgeColor = accentColor;
        durumMetni = 'Bekliyor';
    }

    // Saat Aralığı Ayrıştırma
    String saatAraligi = 'Tüm Gün';
    if (davet.not != null) {
      final regex = RegExp(r'^\[Saat:\s*(\d{2}:\d{2})\s*-\s*(\d{2}:\d{2})\]');
      final match = regex.firstMatch(davet.not!);
      if (match != null) {
        saatAraligi = '${match.group(1)} - ${match.group(2)}';
      }
    }

    return Card(
      elevation: 3,
      shadowColor: Colors.black12,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: cardBg,
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Üst Başlık Satırı
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    davet.misafirAdSoyad,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    durumMetni,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            // Bilgi Alanları
            Row(
              children: [
                const Icon(Icons.credit_card, size: 16, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Text(
                  davet.plaka,
                  style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                ),
                const SizedBox(width: 20),
                const Icon(Icons.access_time_outlined, size: 16, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Text(
                  saatAraligi,
                  style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF475569)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.person_pin, size: 16, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Davet Eden: ${davet.davetEdenAd ?? 'Bilinmeyen Üye'}',
                    style: const TextStyle(color: Colors.blueGrey),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
