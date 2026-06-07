# Medora Backend — Ana Sayfa & Randevu Arama

Mobil uygulamanın **Ana Sayfa** ve **Randevu Arama Sonuçları** ekranlarının backend'i.
Stack: **Node.js + Express + MySQL** (mysql2).

> Sadece görseldeki 2 ekran kapsanmıştır. Diğer ekranlar (eczaneler, profil, randevu oluşturma akışı vb.) kapsam dışıdır.

## İçerik

```
medora-backend/
├── app.js                       # Express girişi
├── db.js                        # MySQL bağlantı havuzu
├── package.json
├── .env.example
├── migrations/
│   ├── 001_update_medora_v6.sql # Şema güncellemesi (çalıştırılacak)
│   └── 002_rollback_v6.sql      # Geri alma
└── routes/
    ├── lookups.js               # /api/sehirler, /api/branslar
    ├── klinikler.js             # /api/klinikler/populer
    └── randevu.js               # /api/randevu/ara, /api/randevu/slotlar
```

## Kurulum

```bash
cd medora-backend
npm install
cp .env.example .env      # DB bilgilerini doldur
```

Şema güncellemesini uygula (mevcut v5 veritabanı üzerinde, **bir kez**):

```bash
mysql -u root -p medora < migrations/001_update_medora_v6.sql
```

Başlat:

```bash
npm start         # veya: npm run dev  (otomatik reload)
```

## Şema Değişiklikleri (v5 → v6)

| Tablo | Değişiklik | Neden (ekran) |
|-------|-----------|----------------|
| `branslar` | **Yeni tablo** + 14 kayıt | "Branş Seçiniz" dropdown'u |
| `doktorlar` | `unvan` eklendi | "Uzm. Dt. Gökhan Aydın" gösterimi |
| `doktorlar` | `brans_id` (FK → branslar) eklendi | Branşa göre filtreleme |
| `klinikler` | `enlem`, `boylam` eklendi | "2.4km" mesafe hesabı |
| `klinikler` | `klinik_gorsel` eklendi | Popüler klinik kartı görseli |
| `klinikler` | `aktif` eklendi | Pasif klinikleri gizleme |
| (index) | doktor/klinik/randevu/puan/cs/tatil index'leri | Arama & müsaitlik performansı |
| `v_klinik_puan`, `v_doktor_puan` | **Yeni view** | Ortalama puan (4.8 / 4.7) |

Puanlar `puanlamalar` tablosunda **doktor** bazında tutulur; klinik puanı = doktorlarının
puan ortalaması (`v_klinik_puan`).

## API Uçları

### Ekran 1 — Ana Sayfa

**Şehir listesi** — `GET /api/sehirler`
```json
["Ankara", "İstanbul", "İzmir"]
```

**Branş listesi** — `GET /api/branslar`
```json
[{ "brans_id": "...", "ad": "Kardiyoloji", "slug": "kardiyoloji" }]
```

**Popüler klinikler** — `GET /api/klinikler/populer?sehir=İstanbul&lat=41.01&lng=28.97&limit=10`
> `lat`/`lng` verilirse `mesafe_km` Haversine ile hesaplanır; verilmezse `null` döner.
```json
[{
  "klinik_id": "...", "ad": "Medicana Sanlık", "sehir": "İstanbul",
  "klinik_gorsel": "https://...", "ortalama_puan": 4.8,
  "puan_sayisi": 312, "mesafe_km": 2.4
}]
```

### Ekran 1 "Randevu Ara" → Ekran 2 — Sonuçlar

`GET /api/randevu/ara?sehir=İstanbul&brans_id=...&tarih=2026-06-10`
> `brans_id` yerine `uzmanlik=Ortodonti` de gönderilebilir. `tarih` zorunludur.
> Sadece o gün **çalışan**, **tatilde olmayan** ve doktor_status=1 olan doktorlar döner.
```json
{
  "tarih": "2026-06-10", "adet": 2,
  "sonuclar": [{
    "doktor_id": "...", "ad_soyad": "Gökhan Aydın", "unvan": "Uzm. Dt.",
    "uzmanlik": "Ortodonti", "gorsel": "https://...",
    "klinik": { "klinik_id": "...", "ad": "Gama Ortodonti", "sehir": "İstanbul", "ilce": "Kadıköy" },
    "ortalama_puan": 4.7, "puan_sayisi": 128,
    "musait_slot_sayisi": 6, "en_erken_saat": "09:30"
  }]
}
```

**Seçilen doktorun boş saatleri** — `GET /api/randevu/slotlar?doktor_id=...&tarih=2026-06-10`
```json
{ "doktor_id": "...", "tarih": "2026-06-10", "slotlar": ["09:30","10:00","10:30"] }
```
Slotlar `calisma_saatleri`den üretilir; mola, dolu randevular (iptal hariç) ve
bugünün geçmiş saatleri çıkarılır.

## Önemli Varsayımlar

Bu iki noktayı kendi verinize göre teyit edin:

1. **`calisma_saatleri.haftanin_gunu`** → ISO konvansiyonu varsayıldı: **1=Pazartesi … 7=Pazar**
   (`routes/randevu.js` → `isoHaftaninGunu`). Farklıysa o fonksiyonu güncelleyin.
2. **`randevular.durum`** ENUM'unda iptal değeri **`'iptal'`** varsayıldı. ENUM değerleriniz
   farklıysa `routes/randevu.js` içindeki `durum <> 'iptal'` koşulunu güncelleyin.
3. Branş eşlemesi için mevcut doktorların `brans_id` alanı doldurulmalı (migration sadece
   kolonu ekler; `uzmanlik` metnine göre tek seferlik UPDATE çalıştırabilirsiniz).
