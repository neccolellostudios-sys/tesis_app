import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';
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

  final TextEditingController _plakaController = TextEditingController();
  final SpeechToText _speech = SpeechToText();
  final ImagePicker _imagePicker = ImagePicker();
  bool _isListening = false;
  bool _webhookLoading = false;
  static final Uri _webhookUri = Uri.parse('https://3li7zew7.rpcld.com/webhook/vale-sorgu');

  String _normalizePlate(String text) {
    return text.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
  }

  Future<void> _webhookGonder(Map<String, String> body, String islemAdi) async {
    if (_webhookLoading) return;
    setState(() => _webhookLoading = true);
    try {
      final response = await http.post(
        _webhookUri,
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      if (!mounted) return;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Sunucu ${response.statusCode} koduyla yanıt verdi.');
      }
      final result = utf8.decode(response.bodyBytes).trim();
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('$islemAdi başarılı'),
          content: SelectableText(result.isEmpty ? 'İşlem başarıyla tamamlandı.' : result),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$islemAdi sırasında hata oluştu: $e'),
        backgroundColor: Colors.redAccent,
      ));
    } finally {
      if (mounted) setState(() => _webhookLoading = false);
    }
  }

  Future<void> _sesliPlakaSorgula() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }
    final available = await _speech.initialize(
      onError: (error) {
        if (!mounted) return;
        setState(() => _isListening = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Ses tanıma hatası: ${error.errorMsg}'),
          backgroundColor: Colors.redAccent,
        ));
      },
    );
    if (!available) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Ses tanıma bu cihazda kullanılamıyor.'),
        backgroundColor: Colors.redAccent,
      ));
      return;
    }
    setState(() => _isListening = true);
    await _speech.listen(
      // ignore: deprecated_member_use
      localeId: 'tr_TR',
      onResult: (result) async {
        final plate = _normalizePlate(result.recognizedWords);
        if (mounted) _plakaController.text = plate;
        if (result.finalResult && plate.isNotEmpty) {
          await _speech.stop();
          if (mounted) setState(() => _isListening = false);
          await _webhookGonder({'tip': 'sorgu', 'plaka': plate}, 'Plaka sorgusu');
        }
      },
    );
  }

  Future<void> _ihlalBildir() async {
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 75,
      );
      if (photo == null || !mounted) return;
      final controller = TextEditingController(text: _plakaController.text);
      var dialogListening = false;
      final plate = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('İhlal Bildir'),
            content: TextField(
              controller: controller,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Plaka',
                hintText: 'Örn: 34 ABC 123',
                suffixIcon: IconButton(
                  tooltip: dialogListening ? 'Dinlemeyi durdur' : 'Sesle plaka gir',
                  icon: Icon(dialogListening ? Icons.mic : Icons.mic_none,
                      color: dialogListening ? Colors.red : null),
                  onPressed: () async {
                    if (dialogListening) {
                      await _speech.stop();
                      setDialogState(() => dialogListening = false);
                      return;
                    }
                    final available = await _speech.initialize();
                    if (!available) return;
                    setDialogState(() => dialogListening = true);
                    await _speech.listen(
                      // ignore: deprecated_member_use
                      localeId: 'tr_TR',
                      onResult: (result) {
                        controller.text = _normalizePlate(result.recognizedWords);
                        if (result.finalResult) {
                          _speech.stop();
                          setDialogState(() => dialogListening = false);
                        }
                      },
                    );
                  },
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('İptal'),
              ),
              FilledButton(
                onPressed: () {
                  final normalized = _normalizePlate(controller.text);
                  if (normalized.isEmpty) {
                    ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(
                      content: Text('Lütfen ihlal için bir plaka girin.'),
                      backgroundColor: Colors.redAccent,
                    ));
                    return;
                  }
                  Navigator.pop(dialogContext, normalized);
                },
                child: const Text('Gönder'),
              ),
            ],
          ),
        ),
      );
      await _speech.stop();
      controller.dispose();
      if (plate == null || !mounted) return;
      final imageBase64 = base64Encode(await photo.readAsBytes());
      if (!mounted) return;
      await _webhookGonder(
        {'tip': 'ihlal', 'plaka': plate, 'foto': imageBase64},
        'İhlal bildirimi',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('İhlal bildirimi hazırlanırken hata oluştu: $e'),
        backgroundColor: Colors.redAccent,
      ));
    }
  }

  @override
  void initState() {
    super.initState();
    _loadGununDavetleri();
  }

  @override
  void dispose() {
    _speech.cancel();
    _plakaController.dispose();
    super.dispose();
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
      if (!mounted) return;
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(
                        controller: _plakaController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText: 'Sesli Plaka Sorgula',
                          hintText: 'Mikrofona dokunup plakayı söyleyin',
                          prefixIcon: const Icon(Icons.credit_card_outlined),
                          suffixIcon: IconButton(
                            tooltip: _isListening ? 'Dinlemeyi durdur' : 'Sesle plaka sorgula',
                            onPressed: _webhookLoading ? null : _sesliPlakaSorgula,
                            icon: Icon(
                              _isListening ? Icons.mic : Icons.mic_none,
                              color: _isListening ? Colors.red : accentColor,
                            ),
                          ),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _webhookLoading ? null : _ihlalBildir,
                          icon: const Icon(Icons.report_problem_outlined),
                          label: Text(_webhookLoading ? 'İşlem yapılıyor...' : 'İhlal Bildir'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.redAccent,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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
