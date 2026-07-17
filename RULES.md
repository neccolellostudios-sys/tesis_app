
# RULES.md - Codex ve Visionary için Zorunlu Kurallar
Her /codex session başında bu dosya okunmalıdır.

## Supabase Kolon Kuralları
- Kolon isimlerini ASLA uydurma. SCHEMA.md'den oku.
- uyeler tablosu → plaka kolonu = `plate` (İngilizce)
- misafirler tablosu → plaka kolonu = `arac_plaka`
- misafir_davetleri tablosu → plaka kolonu = `plaka`
- kayit_tipi değerleri: `uye`, `misafir`, `tanimsiz` (Türkçe karakter YOK)
- durum değerleri (misafir_davetleri): `bekliyor`, `geldi`, `gelmedi`, `iptal`

## Flutter Kuralları
- Yeni dosya oluşturmadan önce mevcut dosyaları kontrol et
- Her yeni özellik için test yaz
- Kanıt komutu: `flutter test test/widget_test.dart`
- Türkçe karakter normalizasyonu gereken her aramada mevcut pattern'i kullan

## Mimari Kurallar
- Roller: uye / personel / yonetici / super_admin / danisma / vale / misafir
- Rota koruması: addPostFrameCallback pattern kullan
- Global rol state: UserSession üzerinden yönet
- Misafir oturumu kapatıldığında rol state sıfırlanmalı

## Dosya Konumları
- Proje: C:\_Yeni_Projeler\tesis_app
- Supabase project ref: fgmqxzbcpkbuowvwgwzs (eu-north-1)
- Storage bucket: ihlal-fotograflari (Public)

## Session Sonu Zorunluluğu
Her /codex session sonunda CURRENT_STATE.md güncelle:
- Tamamlanan işi yaz
- Açık sorunları yaz
- Sonraki adımı yaz