import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import 'screens/dashboard_screen.dart';
import 'screens/misafir_giris_ekrani.dart';
import 'screens/rol_secim_ekrani.dart';
import 'screens/vale_ana_sayfa.dart';
import 'screens/danisma_ana_sayfa.dart';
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
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final StreamSubscription<AuthState> _authSubscription;
  RealtimeChannel? _davetKanali;
  OverlayEntry? _arrivalOverlay;
  Timer? _arrivalOverlayTimer;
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
              _showArrivalOverlay(isim);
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

  void _showArrivalOverlay(String isim) {
    final context = _navigatorKey.currentContext;
    if (context == null) return;

    _removeArrivalOverlay();
    final overlay = Overlay.of(context);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => ArrivalOverlayBanner(
        guestName: isim,
        onDismiss: () {
          if (_arrivalOverlay == entry) _removeArrivalOverlay();
        },
      ),
    );
    _arrivalOverlay = entry;
    overlay.insert(entry);
    _arrivalOverlayTimer =
        Timer(const Duration(seconds: 5), _removeArrivalOverlay);
  }

  void _removeArrivalOverlay() {
    _arrivalOverlayTimer?.cancel();
    _arrivalOverlayTimer = null;
    _arrivalOverlay?.remove();
    _arrivalOverlay = null;
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    _davetDinlemeyiDurdur();
    _removeArrivalOverlay();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tesis Vale Uygulaması',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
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
      case UserRole.danisma:
        return const ValeAnaSayfa();
      case UserRole.danisma:
        return const DanismaAnaSayfa();
      case UserRole.misafir:
        return const MisafirGirisEkrani();
    }
  }
}

class ArrivalOverlayBanner extends StatefulWidget {
  const ArrivalOverlayBanner({
    super.key,
    required this.guestName,
    required this.onDismiss,
  });

  final String guestName;
  final VoidCallback onDismiss;

  @override
  State<ArrivalOverlayBanner> createState() => _ArrivalOverlayBannerState();
}

class _ArrivalOverlayBannerState extends State<ArrivalOverlayBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.35),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: SlideTransition(
          key: const Key('arrival-overlay-slide'),
          position: _slideAnimation,
          child: Dismissible(
            key: const Key('arrival-overlay-dismissible'),
            direction: DismissDirection.up,
            onDismissed: (_) => widget.onDismiss(),
            child: Material(
              key: const Key('arrival-overlay-banner'),
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF064E3B), Color(0xFF10B981)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x55064E3B),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.white24,
                      child:
                          Icon(Icons.how_to_reg_rounded, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Misafiriniz geldi',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.guestName} tesise giriş yaptı.',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('arrival-overlay-close'),
                      tooltip: 'Bildirimi kapat',
                      onPressed: widget.onDismiss,
                      icon: const Icon(Icons.close_rounded,
                          color: Colors.white70),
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
