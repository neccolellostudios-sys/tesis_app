import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import 'screens/dashboard_screen.dart';
import 'screens/misafir_giris_ekrani.dart';
import 'screens/rol_secim_ekrani.dart';
import 'screens/vale_ana_sayfa.dart';
import 'services/user_session.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  late final StreamSubscription<AuthState> _authSubscription;
  RealtimeChannel? _davetKanali;
  Session? _session;

  @override
  void initState() {
    super.initState();
    _session = Supabase.instance.client.auth.currentSession;
    UserSession.setAuthenticated(_session != null);
    if (_session != null) {
      _davetBildirimleriniDinle(_session!.user.id);
    }

    _authSubscription =
        Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      setState(() => _session = data.session);

      if (data.event == AuthChangeEvent.signedIn && data.session != null) {
        UserSession.setAuthenticated(true);
        _davetBildirimleriniDinle(data.session!.user.id);
      } else if (data.event == AuthChangeEvent.signedOut) {
        UserSession.clear();
        _davetDinlemeyiDurdur();
      }
    });
  }

  // Üyenin kendi davetlerinde 'geldi' durumuna geçiş olduğunda anlık bildirim gösterir
  void _davetBildirimleriniDinle(String uyeId) {
    _davetDinlemeyiDurdur();
    _davetKanali = Supabase.instance.client
        .channel('misafir_davetleri_$uyeId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'misafir_davetleri',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'davet_eden_uye_id',
            value: uyeId,
          ),
          callback: (payload) {
            final yeniKayit = payload.newRecord;
            if (yeniKayit['durum'] == 'geldi') {
              final ad = yeniKayit['misafir_ad']?.toString() ?? '';
              final soyad = yeniKayit['misafir_soyad']?.toString() ?? '';
              final adSoyad = '$ad $soyad'.trim();
              final isim = adSoyad.isNotEmpty ? adSoyad : 'Misafiriniz';
              _messengerKey.currentState?.showSnackBar(
                SnackBar(
                  content: Text('🎾 $isim tesise giriş yaptı.'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          },
        )
        .subscribe();
  }

  void _davetDinlemeyiDurdur() {
    if (_davetKanali != null) {
      Supabase.instance.client.removeChannel(_davetKanali!);
      _davetKanali = null;
    }
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    _davetDinlemeyiDurdur();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tesis Vale Uygulaması',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6366F1),
          primary: const Color(0xFF1E293B),
          secondary: const Color(0xFF6366F1),
        ),
        useMaterial3: true,
      ),
      home: _homeForCurrentSession(),
    );
  }

  Widget _homeForCurrentSession() {
    if (UserSession.role == UserRole.misafir) {
      return const MisafirGirisEkrani();
    }
    if (_session == null || UserSession.role == null) {
      return const RolSecimEkrani();
    }
    switch (UserSession.role!) {
      case UserRole.uye:
        return const DashboardScreen();
      case UserRole.personel:
        return const ValeAnaSayfa();
      case UserRole.misafir:
        return const MisafirGirisEkrani();
    }
  }
}
