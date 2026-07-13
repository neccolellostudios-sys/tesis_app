# PLAN: Rol Tabanlı Giriş ve Misafir Daveti Geliştirmeleri

Bu plan, tesis uygulamasında rol tabanlı giriş yönetimi ve misafir daveti iyileştirmelerini içerir.

## Rota ve Yetki Matrisi (Client-Side Guards)
- **Üye Rolü:** `DashboardScreen`, `MisafirDavetiScreen`. `ValeAnaSayfa`, `ValeGecmisScreen` ve `MisafirGirisEkrani` ekranlarına erişimi engellenir.
- **Personel Rolü:** `ValeAnaSayfa`, `ValeGecmisScreen`. Üye panellerine ve `MisafirGirisEkrani`'na erişimi engellenir.
- **Misafir Rolü:** `MisafirGirisEkrani`. Üye ve Personel panellerine erişimi engellenir.
- **Reaktif Korumalar:** Korumalı her ekran, ilk kare derlendikten sonra (`WidgetsBinding.instance.addPostFrameCallback`) veya reaktif dinleyiciler aracılığıyla aktif rol durumunu kontrol eder. Rol uyuşmazlığında veya oturum sonlandığında (auth-expiry) anında `GirisEkrani`'na veya `RolSecimEkrani`'na yönlendirir.

## Rocks (Hedefler)

### Rock 1: Paylaşım Paketi Entegrasyonu
- **Yapılacaklar:** `pubspec.yaml` dosyasına `share_plus` paketi eklenecek ve bağımlılıklar yüklenecek.
- **Kanıt Komutu:** `flutter pub get; flutter analyze`

### Rock 2: Rol Seçim Ekranı, Misafir Girişi ve Rota Korumaları
- **Yapılacaklar:** 
  - `lib/screens/rol_secim_ekrani.dart` dosyası oluşturulacak. Üye, Misafir ve Personel modları için premium kartlar tasarlanacak. "Misafirim" kartına tıklandığında bir davetiye kodu doğrulama diyaloğu açılacak.
  - `lib/screens/giris_ekrani.dart` içine "Misafir Girişi" butonu eklenecek. Buraya veya rol seçimindeki diyaloğa girilen davet kodunun geçerliliği (durumunun `bekliyor` olması, tarihin Türkiye saat dilimine göre bugün veya gelecekte olması) kontrol edildikten sonra doğrudan `MisafirGirisEkrani`'na yönlendirilecek.
  - Davet kodu doğrulama UI'ı; yükleme göstergeleri, boş kod uyarıları ve "kullanılmış/iptal/süresi dolmuş" durumları için özel geri bildirimler barındıracak.
  - Uygulama genelinde (global) rol durumu tutulacak. Rol durumu çıkış yapıldığında veya misafir oturumu kapatıldığında sıfırlanacak.
  - `test/widget_test.dart` güncellenerek:
    - Her rolün yetkisiz ekranlara erişimini engelleyen rota korumaları,
    - Giriş ve çıkış saatleri doğrulama mantığı,
    - Türkçe arama normalizasyonu,
    - Çok satırlı Regex not ayrıştırması,
    - Çıkış yapıldığında rol sıfırlanması test senaryolarıyla mocklanarak doğrulanacaktır.
- **Kanıt Komutu:** `flutter test test/widget_test.dart`

### Rock 3: Üye Dashboard Ekranının Güncellenmesi
- **Yapılacaklar:** `lib/screens/dashboard_screen.dart` ekranı üye paneli olacak şekilde güncellenecek, vale gibi personel yetkileri bu ekrandan kaldırılacak veya gizlenecek. `ValeAnaSayfa`'ya üye olarak girilmesini engelleyen istemci tarafı koruması eklenecek.
- **Kanıt Komutu:** `flutter test test/widget_test.dart`

### Rock 4: Misafir Davet Ekranı İyileştirmeleri
- **Yapılacaklar:** 
  - `lib/screens/misafir_daveti_screen.dart` ekranına arama çubuğu, filtreleme sekmeleri (Hepsi, Bekliyor, Geldi, İptal), saat aralığı seçimi (Giriş/Çıkış saati) ve QR kodu için "Paylaş" butonu eklenecek.
  - Arama işleminde Türkçe karakter duyarlı normalizasyon (Turkish case-insensitive matching: `I/İ/ı/i` dönüşümleri) uygulanacak. Arama; misafir adı, soyadı, plaka ve notlar alanlarında yapılacak.
  - Giriş/Çıkış saatleri veritabanı şemasını bozmamak için `notlar` alanına `[Saat: HH:MM - HH:MM] Kullanıcı Notu` formatında yazılacak. Çekerken Regex (`^\[Saat:\s*(\d{2}:\d{2})\s*-\s*(\d{2}:\d{2})\]\s*([\s\S]*)$`) ile ayrıştırılıp kullanıcının kendi notu korunarak gösterilecek. Eski formatta (prefix bulunmayan) kayıtlar tüm gün davet sayılacak ve metnin tamamı not olarak gösterilecek.
  - Giriş saatinin çıkış saatinin öncesinde olması kontrol edilecek. Gecelik saat aralıkları geçersiz sayılacak.
  - "Paylaş" butonu `share_plus` kullanarak şu formatta yerel paylaşım sayfası açacak:
    `Tesis Giriş Davetiyeniz\nMisafir: $adSoyad\nPlaka: $plaka\nTarih: $tarih $saatAraligi\nDavetiye Kodu: $id` (Saat aralığı yoksa yerine "Tüm gün" yazılacak).
- **Kanıt Komutu:** `flutter test test/widget_test.dart`

### Rock 5: Premium Giriş Bildirimi (Overlay)
- **Yapılacaklar:** `lib/main.dart` real-time dinleyicisindeki snackbar bildirimi, ekranın üstünden aşağı kayarak inen animasyonlu premium bir overlay banner'a dönüştürülecek.
- **Kanıt Komutu:** `flutter test test/widget_test.dart`
