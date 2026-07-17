# Database Schema Documentation
Bu dosya Codex ve Gemini tarafından her işlemde referans alınmalıdır.

---

## ⚠️ BİLİNEN TUZAKLAR (Codex mutlaka oku)

- `kayit_tipi` değerleri Türkçe karakter kabul ETMEZ: `tanimsiz` yaz, `tanımsız` YAZMA
- `uyeler` tablosu plaka için `plate` kolonunu kullanır (İngilizce)
- `misafirler` tablosu plaka için `arac_plaka` kolonunu kullanır
- `misafir_davetleri` tablosu plaka için `plaka` kolonunu kullanır
- Supabase AI tool node'larında `$('NodeAdı')` back-reference ÇALIŞMAZ
- `kullanicilar.yetki` enum değerleri: personel/yonetici/super_admin/danisma/vale

---

## İŞ KURALLARI

- Misafir girişi için davet_eden üyenin tesiste bulunması gerekir
- QR doğrulamada `misafir_davetleri.durum` = 'bekliyor' olmalı
- Mahmut = ödeme yapmayan misafir (sadece iç kullanım, dışa yansıtılmaz)

---

## Table: `misafir_davetleri`
Dart model: `MisafirDaveti`

| Kolon | Tip | Kısıtlar | Dart |
|-------|-----|----------|------|
| id | uuid | PK | id (String) |
| davet_eden_id | uuid | NOT NULL, auth.uid() | davetEdenId (String?) |
| davet_eden_ad | text | Davet edenin adı | davetEdenAd (String?) |
| misafir_ad | text | - | misafirAd (String) |
| misafir_soyad | text | - | misafirSoyad (String) |
| kisi_sayisi | int4 | default 1 | kisiSayisi (int?) |
| plaka | text | - | plaka (String) |
| gelis_tarihi | date | - | gelisTarihi (String?) |
| not | text | Saat formatı: [Saat: HH:MM - HH:MM] | not (String?) |
| durum | text | 'bekliyor'/'geldi'/'gelmedi'/'iptal' | durum (String?) |
| created_at | timestamptz | default now() | createdAt (String?) |
| davet_eden_uye_id | uuid | FK uyeler | davetEdenUyeId (String?) |

---

## Table: `kullanicilar`

| Kolon | Tip | Kısıtlar |
|-------|-----|----------|
| id | uuid | PK, gen_random_uuid() |
| ad | text | NOT NULL |
| soyad | text | NOT NULL |
| telefon | text | NOT NULL |
| email | text | NOT NULL, UNIQUE |
| sifre_hash | text | NOT NULL |
| durum | text | 'beklemede'/'aktif'/'pasif', default 'beklemede' |
| roller | text[] | default '{}' |
| yetki | text | 'personel'/'yonetici'/'super_admin'/'danisma'/'vale', default 'personel' |
| created_at | timestamptz | default now() |

---

## Table: `uyeler`

| Kolon | Tip | Kısıtlar |
|-------|-----|----------|
| id | uuid | PK |
| ad_soyad | text | NOT NULL |
| plate | text | UNIQUE (İngilizce kolon adı!) |
| telefon | text | - |
| mail | text | - |

---

## Table: `misafirler`

| Kolon | Tip | Kısıtlar |
|-------|-----|----------|
| id | uuid | PK |
| arac_plaka | text | (İngilizce değil, Türkçe kolon adı!) |
| odeme_durumu | text | 'aktif'/'pasif'/'belirtilmedi' |

---

## Table: `ihlaller`

| Kolon | Tip | Kısıtlar |
|-------|-----|----------|
| id | uuid | PK |
| plate | text | - |
| tarih | timestamptz | - |
| foto_url | text | Storage: ihlal-fotograflari bucket |
| not | text | - |

---

## Table: `vale_kayitlari`

| Kolon | Tip | Kısıtlar |
|-------|-----|----------|
| id | uuid | PK |
| plaka | text | - |
| giris_saati | timestamptz | - |
| cikis_saati | timestamptz | - |
|| kayit_tipi | text | 'uye'/'misafir'/'davetli'/'tanimsiz' (Türkçe karakter YOK!) |
