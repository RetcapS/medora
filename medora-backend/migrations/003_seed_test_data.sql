-- =====================================================================
-- Medora - TEST verisi (geliştirme/deneme amaçlı)
-- 001_update_medora_v6.sql çalıştırıldıktan SONRA çalıştırın.
-- Sabit UUID'ler kullanılır -> tekrar çalıştırınca çakışmaz (INSERT IGNORE).
-- =====================================================================
SET NAMES utf8mb4;

-- Branş id'lerini ada göre değişkene al
SET @b_ortodonti  = (SELECT brans_id FROM branslar WHERE ad = 'Ortodonti'   LIMIT 1);
SET @b_kardiyoloji = (SELECT brans_id FROM branslar WHERE ad = 'Kardiyoloji' LIMIT 1);

-- --- Klinikler (İstanbul) -------------------------------------------
INSERT IGNORE INTO klinikler
  (klinik_id, ad, eposta, sifre_hash, telefon, adres, sehir, ilce, enlem, boylam, klinik_gorsel, onaylandi, aktif)
VALUES
  ('11111111-1111-1111-1111-111111111111', 'Gama Ortodonti', 'gama@medora.test', 'x', '02161112233', 'Bağdat Cad. No:1', 'İstanbul', 'Kadıköy',  40.990000, 29.030000, 'https://picsum.photos/seed/gama/200', 1, 1),
  ('22222222-2222-2222-2222-222222222222', 'Kazan Denta',    'kazan@medora.test','x', '02164445566', 'Acıbadem Cad. No:5', 'İstanbul', 'Üsküdar', 41.005000, 29.050000, 'https://picsum.photos/seed/kazan/200', 1, 1),
  ('33333333-3333-3333-3333-333333333333', 'Medicana Sağlık','medi@medora.test', 'x', '02167778899', 'Barbaros Bul. No:9', 'İstanbul', 'Beşiktaş',41.043000, 29.007000, 'https://picsum.photos/seed/medi/200', 1, 1);

-- --- Doktorlar ------------------------------------------------------
INSERT IGNORE INTO doktorlar
  (doktor_id, klinik_id, ad_soyad, unvan, uzmanlik, brans_id, telefon, eposta, doktor_status, doktor_gorsel)
VALUES
  ('aaaaaaa1-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', 'Gökhan Aydın', 'Uzm. Dt.', 'Ortodonti', @b_ortodonti, '05001112233', 'gokhan@medora.test', 1, 'https://i.pravatar.cc/100?img=11'),
  ('aaaaaaa2-0000-0000-0000-000000000002', '22222222-2222-2222-2222-222222222222', 'Betül Kazan',  'Uzm. Dt.', 'Ortodonti', @b_ortodonti, '05004445566', 'betul@medora.test',  1, 'https://i.pravatar.cc/100?img=5'),
  ('aaaaaaa3-0000-0000-0000-000000000003', '33333333-3333-3333-3333-333333333333', 'Ayşe Demir',   'Uzm. Dr.', 'Kardiyoloji', @b_kardiyoloji, '05007778899', 'ayse@medora.test', 1, 'https://i.pravatar.cc/100?img=20');

-- --- Çalışma saatleri (Pzt-Cuma = 1..5, 09:00-17:00, 30 dk slot, 12:00-13:00 mola) ---
INSERT IGNORE INTO calisma_saatleri
  (cs_id, doktor_id, haftanin_gunu, baslangic_saati, bitis_saati, slot_suresi_dakika, mola_baslangic, mola_bitis, aktif)
SELECT
  CONCAT(d.doktor_id, '-cs-', g.gun), d.doktor_id, g.gun, '09:00:00', '17:00:00', 30, '12:00:00', '13:00:00', 1
FROM (SELECT doktor_id FROM doktorlar WHERE doktor_id LIKE 'aaaaaaa%') d
JOIN (SELECT 1 gun UNION SELECT 2 UNION SELECT 3 UNION SELECT 4 UNION SELECT 5) g;

-- --- Puanlamalar (ortalama ~4.7 / 4.5 / 4.1 oluşması için) ----------
INSERT IGNORE INTO puanlamalar (puan_id, kullanici_id, doktor_id, randevu_id, puan) VALUES
  ('p0000001-0000-0000-0000-000000000001', 'u0000001-0000-0000-0000-000000000001', 'aaaaaaa1-0000-0000-0000-000000000001', NULL, 5),
  ('p0000002-0000-0000-0000-000000000002', 'u0000001-0000-0000-0000-000000000001', 'aaaaaaa1-0000-0000-0000-000000000001', NULL, 4),
  ('p0000003-0000-0000-0000-000000000003', 'u0000001-0000-0000-0000-000000000001', 'aaaaaaa1-0000-0000-0000-000000000001', NULL, 5),
  ('p0000004-0000-0000-0000-000000000004', 'u0000001-0000-0000-0000-000000000001', 'aaaaaaa2-0000-0000-0000-000000000002', NULL, 4),
  ('p0000005-0000-0000-0000-000000000005', 'u0000001-0000-0000-0000-000000000001', 'aaaaaaa2-0000-0000-0000-000000000002', NULL, 5),
  ('p0000006-0000-0000-0000-000000000006', 'u0000001-0000-0000-0000-000000000001', 'aaaaaaa3-0000-0000-0000-000000000003', NULL, 4);

-- --- (Opsiyonel) bir dolu randevu: slot listesinde 09:00'ın düşmesini görmek için ---
-- INSERT IGNORE INTO randevular (randevu_id, kullanici_id, doktor_id, klinik_id, randevu_tarihi, randevu_saati, durum)
-- VALUES ('r0000001-0000-0000-0000-000000000001','u0000001-0000-0000-0000-000000000001','aaaaaaa1-0000-0000-0000-000000000001','11111111-1111-1111-1111-111111111111', CURDATE() + INTERVAL 2 DAY, '09:00:00', 'onaylandi');
