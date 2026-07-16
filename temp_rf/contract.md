GOAL:
"Personelim" giriş ekranını güncelleyerek tek direkt giriş yerine bir departman seçim ekranı yerleştirmek. Bu ekranda şu an için iki departman listelenecek: "Vale" (yetki/rol: `UserRole.personel`) ve "Danışma Görevlisi" (yetki/rol: `UserRole.danisma`). Gelecekte yeni departmanlar kolayca eklenebilecek genişletilebilir bir mimari kurulacaktır. SCHEMA.md referans alınacaktır.

SPEC:
1. **Departman Model Yapısı (`lib/models/department.dart` veya `lib/screens/departman_secim_ekrani.dart`):**
   - Departmanları temsil eden genişletilebilir bir `Department` sınıfı tanımlanacaktır.
   - Her departmanın ID'si (örn. 'vale', 'danisma'), görünür adı ('Vale', 'Danışma Görevlisi'), ikonu (`IconData`) ve ilişkili `UserRole` rolü olmalıdır.
   - Kolay genişletilebilmesi için statik bir liste (`static const List<Department> departments`) üzerinden yönetilmelidir.
2. **Rol Seçim Ekranı (`lib/screens/rol_secim_ekrani.dart`):**
   - "Danışma Görevlisiyim" kartı tamamen kaldırılacaktır (bu departman artık "Personelim" kartı altından seçilecektir).
   - "Personelim" kartına tıklandığında yeni oluşturulacak `DepartmanSecimEkrani` ekranına yönlendirme yapılacaktır.
3. **Departman Seçim Ekranı (`lib/screens/departman_secim_ekrani.dart`):**
   - Yeni bir ekran oluşturularak departmanlar premium tasarımlı kartlarla listelenecektir.
   - Bir departman seçildiğinde:
     - Eğer aktif kimlik oturumu varsa doğrudan ilgili departman ekranına yönlendirme yapılacaktır.
     - Oturum yoksa, seçilen role uygun olarak `GirisEkrani(role: selectedDepartment.role)` yönlendirmesi yapılacaktır.
4. **Giriş Ekranı (`lib/screens/giris_ekrani.dart`):**
   - Başarılı giriş sonrasında yönlendirmeyi seçilen role göre yapacaktır.
5. **Widget Testleri (`test/widget_test.dart`):**
   - Eski "Danışma Görevlisiyim" giriş testi yeni departman seçimi akışına göre güncellenecektir.
   - "Personelim" tıklandığında departman seçim ekranının açıldığı, oradan "Danışma" veya "Vale" seçildiğinde doğru şekilde login ekranına veya ana ekrana yönlendirildiği test edilecektir.

KEY PATHS:
- [NEW] `lib/screens/departman_secim_ekrani.dart`
- [MODIFY] `lib/screens/rol_secim_ekrani.dart`
- [MODIFY] `lib/screens/giris_ekrani.dart`
- [MODIFY] `test/widget_test.dart`
- [READ] `lib/services/user_session.dart`
- [READ] `SCHEMA.md`

CONSTRAINTS:
- `SCHEMA.md` dosyasındaki kurallara kesinlikle uyulmalıdır (örn: `kullanicilar.yetki` yetkileri).
- Tasarım premium, animasyonlu ve modern olmalıdır.

NON-GOALS:
- Üye veya misafir giriş akışlarına ya da ilişkili ekranlara dokunulmayacaktır.
- Veritabanı şemasında ve Supabase konfigürasyonunda değişiklik yapılmayacaktır.

PROOF:
Run `flutter test test/widget_test.dart` and include its full output in your report.

OUTPUT:
End with a report: files changed (one line each: path + what/why), the proof output, and any deviations from the spec with reasons.
