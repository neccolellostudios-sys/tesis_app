import 'package:flutter/material.dart';
import '../screens/rol_secim_ekrani.dart';
import 'user_session.dart';

mixin RoleGuardMixin<T extends StatefulWidget> on State<T> {
  Set<UserRole> get allowedRoles;
  bool _roleRedirectScheduled = false;

  @override
  void initState() {
    super.initState();
    UserSession.roleNotifier.addListener(_onRoleChanged);
    UserSession.authenticationNotifier.addListener(_onRoleChanged);
    _scheduleRoleCheck();
  }

  void _onRoleChanged() {
    _scheduleRoleCheck();
    if (mounted) setState(() {});
  }

  void _scheduleRoleCheck() {
    if (_roleRedirectScheduled) return;
    _roleRedirectScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _roleRedirectScheduled = false;
      if (!mounted || _hasAccess) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const RolSecimEkrani()),
        (_) => false,
      );
    });
  }

  bool get _hasAccess {
    final role = UserSession.role;
    if (!allowedRoles.contains(role)) return false;
    return role == UserRole.misafir || UserSession.isAuthenticated;
  }

  @override
  void dispose() {
    UserSession.roleNotifier.removeListener(_onRoleChanged);
    UserSession.authenticationNotifier.removeListener(_onRoleChanged);
    super.dispose();
  }
}
