import 'package:flutter/material.dart';
import '../models/misafir_daveti.dart';
import '../services/role_guard.dart';
import '../services/user_session.dart';

class MisafirGirisEkrani extends StatefulWidget {
  final MisafirDaveti? davet;

  const MisafirGirisEkrani({super.key, this.davet});

  @override
  State<MisafirGirisEkrani> createState() => _MisafirGirisEkraniState();
}

class _MisafirGirisEkraniState extends State<MisafirGirisEkrani>
    with RoleGuardMixin<MisafirGirisEkrani> {
  @override
  Set<UserRole> get allowedRoles => const {UserRole.misafir};

  void _cikisYap() {
    UserSession.clear();
  }

  String _tarih(String? value) {
    final date = value == null ? null : DateTime.tryParse(value);
    if (date == null) return '-';
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final davet = widget.davet;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Misafir Paneli',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1E293B),
        actions: [
          IconButton(
            key: const Key('guest-logout'),
            onPressed: _cikisYap,
            tooltip: 'Misafir Oturumunu Kapat',
            icon: const Icon(Icons.logout, color: Colors.white),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              elevation: 6,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const CircleAvatar(
                      radius: 34,
                      backgroundColor: Color(0xFFE0E7FF),
                      child: Icon(Icons.verified_user_outlined,
                          size: 36, color: Color(0xFF6366F1)),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      davet?.misafirAdSoyad.isNotEmpty == true
                          ? 'Hoş geldiniz, ${davet!.misafirAdSoyad}'
                          : 'Hoş geldiniz',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Davetiyeniz doğrulandı. Girişte bu ekranı görevliye gösterebilirsiniz.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.blueGrey),
                    ),
                    const Divider(height: 36),
                    _InfoRow(label: 'Davetiye Kodu', value: davet?.id ?? '-'),
                    _InfoRow(label: 'Plaka', value: davet?.plaka ?? '-'),
                    _InfoRow(
                        label: 'Ziyaret Tarihi',
                        value: _tarih(davet?.ziyaretTarihi)),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _cikisYap,
                        icon: const Icon(Icons.logout),
                        label: const Text('Misafir Oturumunu Kapat'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
              child:
                  Text(label, style: const TextStyle(color: Colors.blueGrey))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
