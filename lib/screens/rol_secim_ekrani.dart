import 'package:flutter/material.dart';
import '../services/user_session.dart';
import 'giris_ekrani.dart';
import 'departman_secim_ekrani.dart';
import 'guest_invitation_dialog.dart';
import 'misafir_giris_ekrani.dart';
import 'dashboard_screen.dart';
import 'vale_ana_sayfa.dart';
import 'danisma_ana_sayfa.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RolSecimEkrani extends StatelessWidget {
  const RolSecimEkrani({super.key});

  Future<void> _misafirGirisi(BuildContext context) async {
    final davet = await showGuestInvitationDialog(context);
    if (davet == null || !context.mounted) return;
    UserSession.selectRole(UserRole.misafir);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => MisafirGirisEkrani(davet: davet),
      ),
      (_) => false,
    );
  }

  void _kimlikGirisi(BuildContext context, UserRole role) {
    UserSession.selectRole(role);
    if (_aktifKimlikOturumuVar()) {
      UserSession.setAuthenticated(true);
      final Widget screen;
      if (role == UserRole.personel) {
        screen = const ValeAnaSayfa();
      } else if (role == UserRole.danisma) {
        screen = const DanismaAnaSayfa();
      } else {
        screen = const DashboardScreen();
      }
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => screen),
        (_) => false,
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => GirisEkrani(role: role)),
    );
  }

  bool _aktifKimlikOturumuVar() {
    try {
      return Supabase.instance.client.auth.currentSession != null;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.apartment_rounded,
                      size: 64, color: Color(0xFF6366F1)),
                  const SizedBox(height: 16),
                  const Text(
                    'Nasıl devam etmek istersiniz?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Size uygun giriş türünü seçin',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.blueGrey),
                  ),
                  const SizedBox(height: 28),
                  _RoleCard(
                    key: const Key('role-member'),
                    icon: Icons.badge_outlined,
                    title: 'Üyeyim',
                    subtitle: 'Üye hizmetleri ve misafir davetleri',
                    color: const Color(0xFF6366F1),
                    onTap: () => _kimlikGirisi(context, UserRole.uye),
                  ),
                  const SizedBox(height: 14),
                  _RoleCard(
                    key: const Key('role-guest'),
                    icon: Icons.confirmation_number_outlined,
                    title: 'Misafirim',
                    subtitle: 'Davetiye kodunuzla hızlı giriş',
                    color: const Color(0xFF0EA5E9),
                    onTap: () => _misafirGirisi(context),
                  ),
                  const SizedBox(height: 14),
                  _RoleCard(
                    key: const Key('role-staff'),
                    icon: Icons.local_parking_rounded,
                    title: 'Personelim',
                    subtitle: 'Departmanınıza özel çalışma alanı',
                    color: const Color(0xFF10B981),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const DepartmanSecimEkrani(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _RoleCard(
                    key: const Key('role-danisma'),
                    icon: Icons.info_outline_rounded,
                    title: 'Danışma Görevlisiyim',
                    subtitle: 'Günün misafir listesi ve QR doğrulama',
                    color: const Color(0xFFF59E0B),
                    onTap: () => _kimlikGirisi(context, UserRole.danisma),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _RoleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 5,
      shadowColor: color.withValues(alpha: .18),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: const TextStyle(color: Colors.blueGrey)),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: color, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
