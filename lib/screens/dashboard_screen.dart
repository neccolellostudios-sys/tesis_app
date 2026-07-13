import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../services/role_guard.dart';
import '../services/user_session.dart';
import 'vale_ana_sayfa.dart';
import 'misafir_daveti_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with RoleGuardMixin<DashboardScreen> {
  @override
  Set<UserRole> get allowedRoles => const {UserRole.uye};

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E293B);
    const accentColor = Color(0xFF6366F1);

    final modules = <_DashboardModule>[
      _DashboardModule(
        title: 'Vale',
        icon: Icons.local_parking,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ValeAnaSayfa()),
        ),
      ),
      _DashboardModule(
        title: 'Misafir Daveti',
        icon: Icons.mail_outline,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MisafirDavetiScreen()),
        ),
      ),
      const _DashboardModule(title: 'Üyelik', icon: Icons.badge_outlined),
      const _DashboardModule(
          title: 'Rezervasyon', icon: Icons.event_available_outlined),
      const _DashboardModule(title: 'Kort Takvimi', icon: Icons.sports_tennis),
      const _DashboardModule(
          title: 'Restoran', icon: Icons.restaurant_outlined),
      const _DashboardModule(
          title: 'Aidat & Ödeme', icon: Icons.receipt_long_outlined),
      const _DashboardModule(title: 'Duyurular', icon: Icons.campaign_outlined),
      const _DashboardModule(title: 'Ayarlar', icon: Icons.settings_outlined),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Tesis Yönetim Asistanı',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: primaryColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Çıkış Yap',
            onPressed: () => _cikisYapOnayla(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 1.1,
          children: modules
              .map((module) => _ModuleCard(
                  module: module,
                  accentColor: accentColor,
                  primaryColor: primaryColor))
              .toList(),
        ),
      ),
    );
  }

  Future<void> _cikisYapOnayla(BuildContext context) async {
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

    if (confirm == true) {
      try {
        await SupabaseService().cikisYap();
      } finally {
        UserSession.clear();
      }
      // Navigasyon, main.dart'taki auth-state dinleyicisi tarafından otomatik yapılır.
    }
  }
}

class _DashboardModule {
  final String title;
  final IconData icon;
  final VoidCallback? onTap;

  const _DashboardModule({required this.title, required this.icon, this.onTap});

  bool get isActive => onTap != null;
}

class _ModuleCard extends StatelessWidget {
  final _DashboardModule module;
  final Color accentColor;
  final Color primaryColor;

  const _ModuleCard(
      {required this.module,
      required this.accentColor,
      required this.primaryColor});

  @override
  Widget build(BuildContext context) {
    final bool active = module.isActive;
    final Color foreground = active ? accentColor : Colors.grey;

    return Card(
      elevation: active ? 4 : 1,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: module.onTap,
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: foreground.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(module.icon, size: 32, color: foreground),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    module.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: active ? primaryColor : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            if (!active)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Yakında',
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
