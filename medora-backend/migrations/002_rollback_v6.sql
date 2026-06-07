-- Medora v6 geri alma (rollback)
SET NAMES utf8mb4;

DROP VIEW IF EXISTS v_doktor_puan;
DROP VIEW IF EXISTS v_klinik_puan;

DROP INDEX idx_tatil_doktor_tarih      ON doktor_tatil;
DROP INDEX idx_cs_doktor_gun           ON calisma_saatleri;
DROP INDEX idx_puanlamalar_doktor      ON puanlamalar;
DROP INDEX idx_randevular_doktor_tarih ON randevular;

DROP INDEX idx_klinikler_aktif      ON klinikler;
DROP INDEX idx_klinikler_sehir_ilce ON klinikler;
ALTER TABLE klinikler
  DROP COLUMN aktif,
  DROP COLUMN klinik_gorsel,
  DROP COLUMN boylam,
  DROP COLUMN enlem;

DROP INDEX idx_doktorlar_status ON doktorlar;
DROP INDEX idx_doktorlar_brans  ON doktorlar;
DROP INDEX idx_doktorlar_klinik ON doktorlar;
ALTER TABLE doktorlar DROP FOREIGN KEY fk_doktorlar_brans;
ALTER TABLE doktorlar
  DROP COLUMN brans_id,
  DROP COLUMN unvan;

DROP TABLE IF EXISTS branslar;
