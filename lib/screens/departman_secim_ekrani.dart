import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/department.dart';
import '../services/user_session.dart';
import 'giris_ekrani.dart';
import 'vale_ana_sayfa.dart';
import 'danisma_ana_sayfa.dart';

class DepartmanSecimEkrani extends StatelessWidget {
  const DepartmanSecimEkrani({super.key, this.hasActiveSession});

  final bool Function()? hasActiveSession;

  bool _aktifKimlikOturumuVar() {
    try {
      return Supabase.instance.client.auth.currentSession != null;
    } catch (_) {
      return false;
    }
  }

  void _departmanSec(BuildContext context, Department department) {
    UserSession.selectRole(department.role);
    if ((hasActiveSession ?? _aktifKimlikOturumuVar)()) {
      UserSession.setAuthenticated(true);
      final Widget screen = department.role == UserRole.danisma
          ? const DanismaAnaSayfa()
          : const ValeAnaSayfa();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => screen),
        (_) => false,
      );
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => GirisEkrani(role: department.role),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text('Departman Seçimi')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.hub_rounded,
                      size: 62, color: Color(0xFF10B981)),
                  const SizedBox(height: 18),
                  const Text('Departmanınızı seçin',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A))),
                  const SizedBox(height: 8),
                  const Text('Görev alanınıza özel çalışma ekranına devam edin',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B))),
                  const SizedBox(height: 30),
                  for (var index = 0;
                      index < Department.departments.length;
                      index++) ...[
                    _DepartmentCard(
                      department: Department.departments[index],
                      index: index,
                      onTap: () =>
                          _departmanSec(context, Department.departments[index]),
                    ),
                    if (index != Department.departments.length - 1)
                      const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DepartmentCard extends StatelessWidget {
  const _DepartmentCard(
      {required this.department, required this.index, required this.onTap});
  final Department department;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color =
        index.isEven ? const Color(0xFF10B981) : const Color(0xFF6366F1);
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 380 + index * 120),
      curve: Curves.easeOutCubic,
      tween: Tween(begin: 0, end: 1),
      builder: (context, value, child) => Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(opacity: value, child: child)),
      child: Material(
        key: Key('department-${department.id}'),
        color: Colors.white,
        elevation: 8,
        shadowColor: color.withValues(alpha: .18),
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: color.withValues(alpha: .16))),
            child: Row(children: [
              Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [color, color.withValues(alpha: .72)]),
                      borderRadius: BorderRadius.circular(18)),
                  child: Icon(department.icon, color: Colors.white, size: 30)),
              const SizedBox(width: 18),
              Expanded(
                  child: Text(department.name,
                      style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B)))),
              Icon(Icons.arrow_forward_rounded, color: color),
            ]),
          ),
        ),
      ),
    );
  }
}
