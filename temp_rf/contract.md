GOAL: Rearrange layout and integrate record package for push-to-talk voice recording in vale_ana_sayfa.dart.

SPEC:
1. Replace `speech_to_text` usage with the `record` package in `lib/screens/vale_ana_sayfa.dart`.
2. Rearrange the layout of `ValeAnaSayfa` to split the screen into two parts:
   - UPPER PART (45% of the screen height):
     - Display a small header: "Tesis Vale Sistemi" (remove the large P icon and the long description text).
     - Display the license plate input field (wide).
     - Display "Plaka Sorgula" button.
     - Display "İhlal Bildir" button.
     - Display "QR Kod Tara" button (if supported).
     - Display the query result card (`_sorguSonucu` card) if a search result exists.
   - LOWER PART (55% of the screen height):
     - Display a large, round, prominent "BAS-KONUŞ" (push-to-talk) button (mic icon, at least 120x120px). When held down (onTapDown), it starts recording audio. When released (onTapUp / onTapCancel), it stops recording.
     - Below it, display a wide text area (so user can type queries manually) and a "Gönder" button to send the typed text query.
3. Voice Recording Webhook Integration:
   - When the user stops recording, upload the recorded audio file as `multipart/form-data` to POST `https://3li7zew7.rpcld.com/webhook/vale-sorgu`.
   - File field name in multipart request: `"data"`.
   - Additional text field: `"tip"` with value `"sorgu"`.
   - Display the webhook response in a Turkish alert dialog.
4. Text Query Integration:
   - When the user types in the wide text area and clicks "Gönder", send a POST to `https://3li7zew7.rpcld.com/webhook/vale-sorgu` with JSON body `{"tip": "sorgu", "plaka": "<text>"}` and show the response in a dialog.
5. Retain all other existing functions (such as QrVerificationHelper, _girisKaydet, state variables, imports except speech_to_text, etc.).
6. Clean up resources properly (AudioRecorder, controllers) in `dispose()`.

KEY PATHS:
- `lib/screens/vale_ana_sayfa.dart`

CONSTRAINTS:
- IMPORTANT: Do NOT execute any external shell commands (such as powershell, cmd, flutter, rg, git, etc.) because subprocess shell execution is blocked by the environment policy.
- Use your file editing capability to modify the files directly.
- The file contents of the target are provided below. Read it and modify it.
- Do not run analysis or test commands yourself. We will run the tests and check the results.

PROOF:
- Report the changes and file modifications made.

FILE CONTENT: `lib/screens/vale_ana_sayfa.dart`
```dart
import 'dart:convert';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart';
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
    _speech.cancel();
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
                          suffixIcon: IconButton(
                            tooltip: _isListening ? 'Dinlemeyi durdur' : 'Sesle plaka sorgula',
                            onPressed: _webhookLoading ? null : _sesliPlakaSorgula,
                            icon: Icon(
                              _isListening ? Icons.mic : Icons.mic_none,
                              color: _isListening ? Colors.red : accentColor,
                            ),
                          ),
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
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _webhookLoading ? null : _ihlalBildir,
                        icon: const Icon(Icons.report_problem_outlined),
                        label: Text(_webhookLoading ? 'İşlem yapılıyor...' : 'İhlal Bildir'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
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

```
