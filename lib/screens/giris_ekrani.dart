import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase_service.dart';
import '../services/user_session.dart';
import 'guest_invitation_dialog.dart';
import 'misafir_giris_ekrani.dart';
import 'dashboard_screen.dart';
import 'vale_ana_sayfa.dart';
import 'danisma_ana_sayfa.dart';

class GirisEkrani extends StatefulWidget {
  final UserRole? role;

  const GirisEkrani({super.key, this.role});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani>
    with SingleTickerProviderStateMixin {
  final SupabaseService _supabaseService = SupabaseService();
  late TabController _tabController;

  // Giriş Form Key ve Kontrolcüleri
  final _girisFormKey = GlobalKey<FormState>();
  final _girisEmailController = TextEditingController();
  final _girisSifreController = TextEditingController();
  bool _girisSifreGizli = true;
  bool _girisLoading = false;

  // Kayıt Form Key ve Kontrolcüleri
  final _kayitFormKey = GlobalKey<FormState>();
  final _kayitAdController = TextEditingController();
  final _kayitSoyadController = TextEditingController();
  final _kayitTelefonController = TextEditingController();
  final _kayitEmailController = TextEditingController();
  final _kayitSifreController = TextEditingController();
  bool _kayitSifreGizli = true;
  bool _kayitLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _girisEmailController.dispose();
    _girisSifreController.dispose();
    _kayitAdController.dispose();
    _kayitSoyadController.dispose();
    _kayitTelefonController.dispose();
    _kayitEmailController.dispose();
    _kayitSifreController.dispose();
    super.dispose();
  }

  // Giriş Yap işlemi
  Future<void> _girisYap() async {
    if (!_girisFormKey.currentState!.validate()) return;

    setState(() {
      _girisLoading = true;
    });

    try {
      await _supabaseService.girisYap(
        email: _girisEmailController.text.trim(),
        sifre: _girisSifreController.text.trim(),
      );

      UserSession.startAuthenticatedSession(
        widget.role ?? UserSession.role ?? UserRole.uye,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Giriş başarılı! Hoş geldiniz.'),
          backgroundColor: Colors.green,
        ),
      );
      _kimlikDogrulanmisEkranaGit();
    } on AuthException catch (e) {
      String mesaj = 'Giriş yapılamadı: ';
      if (e.message.contains('Invalid login credentials')) {
        mesaj += 'E-posta veya şifre hatalı.';
      } else {
        mesaj += e.message;
      }
      _hataGoster(mesaj);
    } catch (e) {
      _hataGoster('Beklenmedik bir hata oluştu: $e');
    } finally {
      if (mounted) {
        setState(() {
          _girisLoading = false;
        });
      }
    }
  }

  // Kayıt Ol işlemi
  Future<void> _kayitOl() async {
    if (!_kayitFormKey.currentState!.validate()) return;

    setState(() {
      _kayitLoading = true;
    });

    final ad = _kayitAdController.text.trim();
    final soyad = _kayitSoyadController.text.trim();

    try {
      await _supabaseService.kayitOl(
        email: _kayitEmailController.text.trim(),
        sifre: _kayitSifreController.text.trim(),
        ad: ad,
        soyad: soyad,
        telefon: _kayitTelefonController.text.trim(),
      );

      if (_supabaseService.isLoggedIn) {
        UserSession.startAuthenticatedSession(UserRole.uye);
      } else {
        UserSession.selectRole(UserRole.uye);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kayıt başarıyla oluşturuldu!'),
          backgroundColor: Colors.green,
        ),
      );
      if (_supabaseService.isLoggedIn) _kimlikDogrulanmisEkranaGit();
    } on AuthException catch (e) {
      String mesaj = 'Kayıt oluşturulamadı: ';
      if (e.message.contains('User already registered')) {
        mesaj += 'Bu e-posta adresi zaten kullanımda.';
      } else if (e.message.contains('Password should be')) {
        mesaj += 'Şifre en az 6 karakter olmalıdır.';
      } else {
        mesaj += e.message;
      }
      _hataGoster(mesaj);
    } catch (e) {
      _hataGoster('Beklenmedik bir hata oluştu: $e');
    } finally {
      if (mounted) {
        setState(() {
          _kayitLoading = false;
        });
      }
    }
  }

  void _hataGoster(String mesaj) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mesaj),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  Future<void> _misafirGirisi() async {
    final davet = await showGuestInvitationDialog(context);
    if (davet == null || !mounted) return;
    UserSession.selectRole(UserRole.misafir);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => MisafirGirisEkrani(davet: davet),
      ),
      (_) => false,
    );
  }

  void _kimlikDogrulanmisEkranaGit() {
    final role = UserSession.role ?? UserRole.uye;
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
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E293B); // Slate Navy
    const accentColor = Color(0xFF6366F1); // Indigo Purple
    const cardBgColor = Colors.white;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Premium Logo İkon Alanı
              Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.local_parking,
                    size: 60,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                child: Text(
                  'Tesis Vale Uygulaması',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Center(
                child: Padding(
                  padding: EdgeInsets.only(top: 6.0),
                  child: Text(
                    'Lütfen giriş yapın veya yeni bir kayıt oluşturun',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Tab ve Form Kartı
              Card(
                elevation: 6,
                shadowColor: Colors.black12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                color: cardBgColor,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Tab Bar Seçici
                    TabBar(
                      controller: _tabController,
                      labelColor: accentColor,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: accentColor,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      labelStyle: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                      tabs: const [
                        Tab(text: 'Giriş Yap', icon: Icon(Icons.login_rounded)),
                        Tab(
                            text: 'Kayıt Ol',
                            icon: Icon(Icons.person_add_rounded)),
                      ],
                    ),
                    const Divider(height: 1, color: Color(0xFFE2E8F0)),

                    // Tab İçerikleri
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                      child: SizedBox(
                        height: 480, // Geniş form yüksekliği
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            // Giriş Formu
                            _buildGirisTab(accentColor),
                            // Kayıt Formu
                            _buildKayitTab(accentColor),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Giriş Yap Sekmesi
  Widget _buildGirisTab(Color accentColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: _girisFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            // E-posta
            TextFormField(
              controller: _girisEmailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'E-posta Adresi',
                prefixIcon: const Icon(Icons.email_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accentColor, width: 2),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Lütfen e-posta adresinizi girin.';
                }
                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                    .hasMatch(value.trim())) {
                  return 'Lütfen geçerli bir e-posta adresi girin.';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            // Şifre
            TextFormField(
              controller: _girisSifreController,
              obscureText: _girisSifreGizli,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _girisYap(),
              decoration: InputDecoration(
                labelText: 'Şifre',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(
                    _girisSifreGizli
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () {
                    setState(() {
                      _girisSifreGizli = !_girisSifreGizli;
                    });
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accentColor, width: 2),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Lütfen şifrenizi girin.';
                }
                if (value.trim().length < 6) {
                  return 'Şifre en az 6 karakter olmalıdır.';
                }
                return null;
              },
            ),
            const SizedBox(height: 36),
            // Giriş Yap Butonu
            ElevatedButton(
              onPressed: _girisLoading ? null : _girisYap,
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 3,
              ),
              child: _girisLoading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.login_rounded),
                        SizedBox(width: 8),
                        Text(
                          'Giriş Yap',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('veya',
                      style: TextStyle(color: Colors.grey.shade600)),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('guest-login-button'),
              onPressed: _misafirGirisi,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.confirmation_number_outlined),
              label: const Text('Misafir Girişi'),
            ),
          ],
        ),
      ),
    );
  }

  // Kayıt Ol Sekmesi
  Widget _buildKayitTab(Color accentColor) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: _kayitFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Ad ve Soyad (Yan yana)
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _kayitAdController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Ad',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: accentColor, width: 2),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Zorunlu';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _kayitSoyadController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Soyad',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: accentColor, width: 2),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Zorunlu';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Telefon
            TextFormField(
              controller: _kayitTelefonController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Telefon Numarası',
                prefixIcon: const Icon(Icons.phone_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accentColor, width: 2),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Lütfen telefon numaranızı girin.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            // E-posta
            TextFormField(
              controller: _kayitEmailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'E-posta Adresi',
                prefixIcon: const Icon(Icons.email_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accentColor, width: 2),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Lütfen e-posta adresinizi girin.';
                }
                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                    .hasMatch(value.trim())) {
                  return 'Lütfen geçerli bir e-posta adresi girin.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            // Şifre
            TextFormField(
              controller: _kayitSifreController,
              obscureText: _kayitSifreGizli,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _kayitOl(),
              decoration: InputDecoration(
                labelText: 'Şifre (Min. 6 Karakter)',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(
                    _kayitSifreGizli
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () {
                    setState(() {
                      _kayitSifreGizli = !_kayitSifreGizli;
                    });
                  },
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: accentColor, width: 2),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Lütfen şifrenizi girin.';
                }
                if (value.trim().length < 6) {
                  return 'Şifre en az 6 karakter olmalıdır.';
                }
                return null;
              },
            ),
            const SizedBox(height: 28),
            // Kayıt Ol Butonu
            ElevatedButton(
              onPressed: _kayitLoading ? null : _kayitOl,
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 3,
              ),
              child: _kayitLoading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.person_add_rounded),
                        SizedBox(width: 8),
                        Text(
                          'Kayıt Ol',
                          style: TextStyle(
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
