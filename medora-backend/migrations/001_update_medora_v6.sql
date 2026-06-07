-- =====================================================================
-- Medora - Şema Güncellemesi v5 -> v6
-- Kapsam: Mobil "Ana Sayfa" + "Randevu Arama Sonuçları" ekranları
-- Veritabanı: MySQL 8.0+ (utf8mb4)
-- Çalıştırma: Bir kez çalıştırın. (MySQL ADD COLUMN IF NOT EXISTS
--             desteklemediği için tekrar çalıştırmadan önce kontrol edin.)
-- =====================================================================

SET NAMES utf8mb4;
SET time_zone = '+03:00';

-- ---------------------------------------------------------------------
-- 1) BRANSLAR (yeni lookup tablosu)
--    "Branş Seçiniz" dropdown'u için. Kardiyoloji, Ortodonti vb.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS branslar (
  brans_id        CHAR(36)      NOT NULL,
  ad              VARCHAR(100)  NOT NULL,
  slug            VARCHAR(120)  NOT NULL,
  aktif           TINYINT(1)    NOT NULL DEFAULT 1,
  olusturma_tarihi TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (brans_id),
  UNIQUE KEY uq_branslar_slug (slug),
  UNIQUE KEY uq_branslar_ad (ad),
  KEY idx_branslar_aktif (aktif)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Sık kullanılan branşlar (UUID'leri uygulama tarafında da üretebilirsiniz)
INSERT IGNORE INTO branslar (brans_id, ad, slug) VALUES
  (UUID(), 'Kardiyoloji',           'kardiyoloji'),
  (UUID(), 'Ortodonti',             'ortodonti'),
  (UUID(), 'Diş Hekimliği',         'dis-hekimligi'),
  (UUID(), 'Dahiliye',              'dahiliye'),
  (UUID(), 'Dermatoloji',           'dermatoloji'),
  (UUID(), 'Göz Hastalıkları',      'goz-hastaliklari'),
  (UUID(), 'Kulak Burun Boğaz',     'kulak-burun-bogaz'),
  (UUID(), 'Kadın Hastalıkları',    'kadin-hastaliklari'),
  (UUID(), 'Çocuk Sağlığı',         'cocuk-sagligi'),
  (UUID(), 'Ortopedi',              'ortopedi'),
  (UUID(), 'Nöroloji',              'noroloji'),
  (UUID(), 'Psikiyatri',            'psikiyatri'),
  (UUID(), 'Üroloji',               'uroloji'),
  (UUID(), 'Fizik Tedavi',          'fizik-tedavi');

-- ---------------------------------------------------------------------
-- 2) DOKTORLAR güncellemesi
--    Ekranda "Uzm. Dt. Gökhan Aydın" gösteriliyor -> unvan alanı gerekli.
--    Branş dropdown'u ile eşleşmesi için brans_id (FK) ekleniyor.
-- ---------------------------------------------------------------------
-- NOT: brans_id'nin collation'ı, FK hatası (errno 150) yaşanmaması için
--      branslar.brans_id ile birebir aynı tutulmuştur.
ALTER TABLE doktorlar
  ADD COLUMN unvan    VARCHAR(50)  NULL AFTER ad_soyad,   -- "Uzm. Dt.", "Prof. Dr." vb.
  ADD COLUMN brans_id CHAR(36) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NULL AFTER uzmanlik;

-- uzmanlik (serbest metin) kalıyor; brans_id yapısal filtre için.
ALTER TABLE doktorlar
  ADD CONSTRAINT fk_doktorlar_brans
    FOREIGN KEY (brans_id) REFERENCES branslar (brans_id)
    ON UPDATE CASCADE ON DELETE SET NULL;

CREATE INDEX idx_doktorlar_klinik  ON doktorlar (klinik_id);
CREATE INDEX idx_doktorlar_brans   ON doktorlar (brans_id);
CREATE INDEX idx_doktorlar_status  ON doktorlar (doktor_status);

-- ---------------------------------------------------------------------
-- 3) KLINIKLER güncellemesi
--    "Popüler Klinikler" kartı: yıldız (4.8) + mesafe (2.4km) + görsel.
--    Mesafe hesabı için konum (enlem/boylam) gerekli -> ekleniyor.
-- ---------------------------------------------------------------------
ALTER TABLE klinikler
  ADD COLUMN enlem         DECIMAL(9,6) NULL AFTER ilce,     -- latitude  (Y)
  ADD COLUMN boylam        DECIMAL(9,6) NULL AFTER enlem,    -- longitude (X)
  ADD COLUMN klinik_gorsel VARCHAR(500) NULL AFTER boylam,   -- kart görseli (URL)
  ADD COLUMN aktif         TINYINT(1)   NOT NULL DEFAULT 1 AFTER onaylandi;

CREATE INDEX idx_klinikler_sehir_ilce ON klinikler (sehir, ilce);
CREATE INDEX idx_klinikler_aktif      ON klinikler (aktif);

-- ---------------------------------------------------------------------
-- 4) Arama / müsaitlik için performans index'leri
-- ---------------------------------------------------------------------
-- Randevu arama: doktor + tarih bazlı dolu slotları hızlı bulmak için
CREATE INDEX idx_randevular_doktor_tarih ON randevular (doktor_id, randevu_tarihi);
-- Puan ortalaması: doktor bazlı agregasyon için
CREATE INDEX idx_puanlamalar_doktor      ON puanlamalar (doktor_id);
-- Çalışma saatleri: o gün çalışan doktorları bulmak için
CREATE INDEX idx_cs_doktor_gun           ON calisma_saatleri (doktor_id, haftanin_gunu);
-- Tatil kontrolü: doktor + tarih aralığı
CREATE INDEX idx_tatil_doktor_tarih      ON doktor_tatil (doktor_id, baslangic_tarihi, bitis_tarihi);

-- ---------------------------------------------------------------------
-- 5) (Opsiyonel ama önerilir) Klinik puan özeti VIEW'ı
--    Puanlar doktor bazında tutuluyor; klinik puanı = doktorlarının
--    puan ortalaması. Her sorguda JOIN yerine bu view kullanılabilir.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_klinik_puan AS
SELECT
  k.klinik_id,
  COALESCE(ROUND(AVG(p.puan), 1), 0)  AS ortalama_puan,
  COUNT(p.puan_id)                     AS puan_sayisi
FROM klinikler k
LEFT JOIN doktorlar  d ON d.klinik_id = k.klinik_id
LEFT JOIN puanlamalar p ON p.doktor_id = d.doktor_id
GROUP BY k.klinik_id;

-- Doktor puan özeti VIEW'ı (Arama sonuçları ekranı 4.7/5 için)
CREATE OR REPLACE VIEW v_doktor_puan AS
SELECT
  d.doktor_id,
  COALESCE(ROUND(AVG(p.puan), 1), 0)  AS ortalama_puan,
  COUNT(p.puan_id)                     AS puan_sayisi
FROM doktorlar d
LEFT JOIN puanlamalar p ON p.doktor_id = d.doktor_id
GROUP BY d.doktor_id;

-- =====================================================================
-- Son. Geri alma (rollback) için 002_rollback dosyasına bakınız.
-- =====================================================================
