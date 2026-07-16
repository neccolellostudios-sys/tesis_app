import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tesis_app/main.dart';
import 'package:tesis_app/models/misafir_daveti.dart';
import 'package:tesis_app/screens/dashboard_screen.dart';
import 'package:tesis_app/screens/departman_secim_ekrani.dart';
import 'package:tesis_app/screens/giris_ekrani.dart';
import 'package:tesis_app/screens/misafir_daveti_screen.dart';
import 'package:tesis_app/screens/misafir_giris_ekrani.dart';
import 'package:tesis_app/screens/rol_secim_ekrani.dart';
import 'package:tesis_app/screens/vale_ana_sayfa.dart';
import 'package:tesis_app/screens/vale_gecmis_screen.dart';
import 'package:tesis_app/screens/danisma_ana_sayfa.dart';
import 'package:tesis_app/services/guest_invitation_validator.dart';
import 'package:tesis_app/services/user_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(UserSession.clear);
  tearDown(UserSession.clear);

  group('Premium geliş bildirimi', () {
    testWidgets('ekranın üstünden kayarak gelir ve kapatılabilir',
        (tester) async {
      var kapatildi = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                ArrivalOverlayBanner(
                  guestName: 'Ayşe Yılmaz',
                  onDismiss: () => kapatildi = true,
                ),
              ],
            ),
          ),
        ),
      );

      final slide = tester.widget<SlideTransition>(
        find.byKey(const Key('arrival-overlay-slide')),
      );
      expect(slide.position.value.dy, lessThan(0));
      await tester.pumpAndSettle();
      expect(slide.position.value, Offset.zero);
      expect(find.text('Ayşe Yılmaz tesise giriş yaptı.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('arrival-overlay-close')));
      expect(kapatildi, isTrue);
    });

    testWidgets('yukarı kaydırılarak kapatılabilir', (tester) async {
      var kapatildi = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                ArrivalOverlayBanner(
                  guestName: 'Misafiriniz',
                  onDismiss: () => kapatildi = true,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(
        find.byKey(const Key('arrival-overlay-dismissible')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();

      expect(kapatildi, isTrue);
    });
  });

  group('Reaktif rota korumaları', () {
    final protectedScreens = <String, Widget>{
      'DashboardScreen': const DashboardScreen(),
      'ValeAnaSayfa': const ValeAnaSayfa(),
      'ValeGecmisScreen': const ValeGecmisScreen(),
      'MisafirDavetiScreen': const MisafirDavetiScreen(),
      'MisafirGirisEkrani': const MisafirGirisEkrani(),
      'DanismaAnaSayfa': const DanismaAnaSayfa(),
    };

    for (final entry in protectedScreens.entries) {
      testWidgets('${entry.key} rol yokken rol seçimine yönlendirir',
          (tester) async {
        await tester.pumpWidget(MaterialApp(home: entry.value));
        await tester.pumpAndSettle();

        expect(find.byType(RolSecimEkrani), findsOneWidget);
        expect(find.text('Nasıl devam etmek istersiniz?'), findsOneWidget);
      });
    }

    testWidgets('rol oturum sırasında temizlenince koruma reaktif çalışır',
        (tester) async {
      UserSession.startAuthenticatedSession(UserRole.uye);
      await tester.pumpWidget(
        const MaterialApp(home: DashboardScreen()),
      );
      await tester.pump();
      expect(find.byType(DashboardScreen), findsOneWidget);

      UserSession.clear();
      await tester.pumpAndSettle();

      expect(find.byType(RolSecimEkrani), findsOneWidget);
    });
  });

  group('Rol giriş ve çıkış akışı', () {
    testWidgets('üye giriş modu seçilince rol kaydedilir', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: RolSecimEkrani()));

      await tester.tap(find.byKey(const Key('role-member')));
      await tester.pumpAndSettle();

      expect(UserSession.role, UserRole.uye);
      expect(find.byType(GirisEkrani), findsOneWidget);
    });

    testWidgets('Personelim departman seçim ekranını açar', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: RolSecimEkrani()));

      expect(find.text('Danışma Görevlisiyim'), findsNothing);
      await tester.tap(find.byKey(const Key('role-staff')));
      await tester.pumpAndSettle();

      expect(find.byType(DepartmanSecimEkrani), findsOneWidget);
      expect(find.text('Vale'), findsOneWidget);
      expect(find.text('Danışma Görevlisi'), findsOneWidget);
    });

    testWidgets('Vale seçimi personel rolüyle giriş ekranını açar',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: RolSecimEkrani()));
      await tester.tap(find.byKey(const Key('role-staff')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('department-vale')));
      await tester.pumpAndSettle();

      expect(UserSession.role, UserRole.personel);
      expect(find.byType(GirisEkrani), findsOneWidget);
      expect(tester.widget<GirisEkrani>(find.byType(GirisEkrani)).role,
          UserRole.personel);
    });

    testWidgets('Danışma seçimi danışma rolüyle giriş ekranını açar',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: RolSecimEkrani()));
      await tester.tap(find.byKey(const Key('role-staff')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('department-danisma')));
      await tester.pumpAndSettle();

      expect(UserSession.role, UserRole.danisma);
      expect(find.byType(GirisEkrani), findsOneWidget);
      expect(tester.widget<GirisEkrani>(find.byType(GirisEkrani)).role,
          UserRole.danisma);
    });

    testWidgets('aktif oturumda departman seçimi doğrudan ana ekranı açar',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: DepartmanSecimEkrani(hasActiveSession: () => true),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('department-danisma')));
      await tester.pumpAndSettle();

      expect(UserSession.role, UserRole.danisma);
      expect(UserSession.isAuthenticated, isTrue);
      expect(find.byType(DanismaAnaSayfa), findsOneWidget);
      expect(find.byType(GirisEkrani), findsNothing);
    });

    testWidgets('misafir çıkışı rolü sıfırlar', (tester) async {
      UserSession.selectRole(UserRole.misafir);
      await tester.pumpWidget(
        const MaterialApp(home: MisafirGirisEkrani()),
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('guest-logout')));
      await tester.pumpAndSettle();

      expect(UserSession.role, isNull);
      expect(find.byType(RolSecimEkrani), findsOneWidget);
    });

    test('kimlik doğrulama çıkışı rolü sıfırlayabilir', () {
      UserSession.startAuthenticatedSession(UserRole.personel);
      expect(UserSession.isAuthenticated, isTrue);
      UserSession.clear();
      expect(UserSession.role, isNull);
      expect(UserSession.isAuthenticated, isFalse);
    });
  });

  group('Misafir daveti doğrulama', () {
    MisafirDaveti davet({
      String durum = 'bekliyor',
      String tarih = '2026-07-15T00:00:00',
    }) {
      return MisafirDaveti(
        id: 'DAVET-1',
        misafirAd: 'Ayşe',
        misafirSoyad: 'Yılmaz',
        plaka: '34ABC123',
        gelisTarihi: tarih,
        durum: durum,
      );
    }

    final now = DateTime.utc(2026, 7, 14, 21, 30); // Türkiye'de 15 Temmuz

    test('yalnızca bekliyor durumunu kabul eder', () {
      expect(
        GuestInvitationValidator.validate(davet(), now: now).durum,
        DavetDogrulamaDurumu.gecerli,
      );
      expect(
        GuestInvitationValidator.validate(davet(durum: 'geldi'), now: now)
            .durum,
        DavetDogrulamaDurumu.kullanilmis,
      );
      expect(
        GuestInvitationValidator.validate(davet(durum: 'iptal'), now: now)
            .durum,
        DavetDogrulamaDurumu.iptal,
      );
      expect(
        GuestInvitationValidator.validate(davet(durum: 'bilinmiyor'), now: now)
            .durum,
        DavetDogrulamaDurumu.gecersiz,
      );
    });

    test('Türkiye yerel gününde bugün ve geleceği kabul eder', () {
      final bugun = GuestInvitationValidator.validate(
        davet(tarih: '2026-07-14T22:00:00Z'), // Türkiye'de 15 Temmuz
        now: now,
      );
      final gelecek = GuestInvitationValidator.validate(
        davet(tarih: '2026-07-16T00:00:00+03:00'),
        now: now,
      );

      expect(bugun.durum, DavetDogrulamaDurumu.gecerli);
      expect(gelecek.durum, DavetDogrulamaDurumu.gecerli);
    });

    test('Türkiye yerel gününden eski daveti reddeder', () {
      final sonuc = GuestInvitationValidator.validate(
        davet(tarih: '2026-07-14T18:00:00Z'), // Türkiye'de 14 Temmuz
        now: now,
      );

      expect(sonuc.durum, DavetDogrulamaDurumu.suresiDolmus);
    });

    test('bulunamayan veya tarihi bozuk daveti reddeder', () {
      expect(
        GuestInvitationValidator.validate(null, now: now).durum,
        DavetDogrulamaDurumu.bulunamadi,
      );
      expect(
        GuestInvitationValidator.validate(
          davet(tarih: 'geçersiz-tarih'),
          now: now,
        ).durum,
        DavetDogrulamaDurumu.suresiDolmus,
      );
    });
  });

  group('Misafir daveti ekran yardımcıları', () {
    MisafirDaveti davet({String? notlar}) => MisafirDaveti(
          id: 'DAVET-42',
          misafirAd: 'IŞIL',
          misafirSoyad: 'İnce',
          plaka: '34 IST 34',
          gelisTarihi: '2026-07-15',
          durum: 'bekliyor',
          not: notlar,
        );

    test('Türkçe I/İ/ı/i dönüşümleriyle tüm alanlarda arar', () {
      final kayit = davet(notlar: 'İç avlu girişinde karşılayın');
      expect(MisafirDavetiHelpers.turkceKucult('Iİıi'), 'ıiıi');
      expect(MisafirDavetiHelpers.aramaylaEslesir(kayit, 'ışıl'), isTrue);
      expect(MisafirDavetiHelpers.aramaylaEslesir(kayit, 'İNCE'), isTrue);
      expect(MisafirDavetiHelpers.aramaylaEslesir(kayit, 'ıst'), isTrue);
      expect(MisafirDavetiHelpers.aramaylaEslesir(kayit, 'iç avlu'), isTrue);
      expect(MisafirDavetiHelpers.aramaylaEslesir(kayit, 'yok'), isFalse);
    });

    test('yapılandırılmış çok satırlı notu regex ile ayrıştırır', () {
      final sonuc = MisafirDavetiHelpers.notuAyristir(
          '[Saat: 09:05 - 18:30] İlk satır\nİkinci satır');
      expect(sonuc.giris, '09:05');
      expect(sonuc.cikis, '18:30');
      expect(sonuc.kullaniciNotu, 'İlk satır\nİkinci satır');
      expect(sonuc.saatAraligi, '09:05 - 18:30');
    });

    test('eski notu korur ve paylaşımda Tüm gün kullanır', () {
      final kayit = davet(notlar: 'Eski format\nçok satırlı not');
      final sonuc = MisafirDavetiHelpers.notuAyristir(kayit.not);
      final metin = MisafirDavetiHelpers.paylasimMetni(kayit, '15.07.2026');
      expect(sonuc.kullaniciNotu, 'Eski format\nçok satırlı not');
      expect(sonuc.saatli, isFalse);
      expect(metin, contains('Tarih: 15.07.2026 Tüm gün'));
      expect(metin, contains('Davetiye Kodu: DAVET-42'));
    });

    test('saatli paylaşım metni zorunlu formatı kullanır', () {
      final kayit = MisafirDaveti(
        id: 'DAVET-42',
        misafirAd: 'Ayşe',
        misafirSoyad: 'Yılmaz',
        plaka: '34ABC123',
        gelisTarihi: '2026-07-15',
        durum: 'bekliyor',
        not: '[Saat: 10:00 - 12:00] Karşılanacak',
      );
      expect(MisafirDavetiHelpers.paylasimMetni(kayit, '15.07.2026'),
          'Tesis Giriş Davetiyeniz\nMisafir: Ayşe Yılmaz\nPlaka: 34ABC123\nTarih: 15.07.2026 10:00 - 12:00\nDavetiye Kodu: DAVET-42\n\nhttps://api.qrserver.com/v1/create-qr-code/?size=300x300&data=DAVET-42');
    });

    test('eşit ve gecelik saat aralıklarını reddeder', () {
      const dokuz = TimeOfDay(hour: 9, minute: 0);
      const onSekiz = TimeOfDay(hour: 18, minute: 0);
      expect(MisafirDavetiHelpers.saatAraligiGecerli(dokuz, onSekiz), isTrue);
      expect(MisafirDavetiHelpers.saatAraligiGecerli(dokuz, dokuz), isFalse);
      expect(MisafirDavetiHelpers.saatAraligiGecerli(onSekiz, dokuz), isFalse);
      expect(
          MisafirDavetiHelpers.notuYapilandir(
              dokuz, onSekiz, '  Kullanıcı notu  '),
          '[Saat: 09:00 - 18:00] Kullanıcı notu');
    });
  });
}
