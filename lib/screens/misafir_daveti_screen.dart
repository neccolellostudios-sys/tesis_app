import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/misafir_daveti.dart';
import '../services/supabase_service.dart';
import '../services/role_guard.dart';
import '../services/user_session.dart';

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

  DateTime? _ziyaretTarihi;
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
      initialDate: _ziyaretTarihi ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (secilen != null) {
      setState(() => _ziyaretTarihi = secilen);
    }
  }

  Future<void> _davetOlustur() async {
    if (!_formKey.currentState!.validate()) return;
    if (_ziyaretTarihi == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Lütfen ziyaret tarihi seçin.'),
            backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() => _kaydediliyor = true);

    try {
      final davet = await _supabaseService.davetOlustur(
        misafirAd: _adController.text.trim(),
        misafirSoyad: _soyadController.text.trim(),
        plaka: _plakaController.text.trim(),
        ziyaretTarihi: _ziyaretTarihi!,
        notlar: _notController.text.trim().isEmpty
            ? null
            : _notController.text.trim(),
      );

      if (!mounted) return;

      _adController.clear();
      _soyadController.clear();
      _plakaController.clear();
      _notController.clear();
      setState(() => _ziyaretTarihi = null);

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
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_davetler.isEmpty)
              _buildBosListe()
            else
              ..._davetler.map(_buildDavetKarti),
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
                  child: Text(_ziyaretTarihi == null
                      ? 'Tarih seçin'
                      : _formatTarih(_ziyaretTarihi!.toIso8601String())),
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
                Text(_formatTarih(davet.ziyaretTarihi),
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF475569))),
              ],
            ),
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
