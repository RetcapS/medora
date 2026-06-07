// Ekran 1 "Randevu Ara" butonu -> Ekran 2 sonuç listesi
// ve seçilen doktor için müsait saat slotları.
const express = require('express');
const pool = require('../db');

const router = express.Router();

// --- Yardımcılar ----------------------------------------------------

// 'YYYY-MM-DD' -> ISO haftanın günü (1=Pazartesi ... 7=Pazar)
// NOT: calisma_saatleri.haftanin_gunu bu konvansiyonda varsayılmıştır.
function isoHaftaninGunu(tarih) {
  const d = new Date(`${tarih}T00:00:00`);
  const js = d.getDay(); // 0=Pazar ... 6=Cumartesi
  return js === 0 ? 7 : js;
}

// 'HH:MM:SS' veya 'HH:MM' -> dakika
function saateDakika(t) {
  if (!t) return null;
  const [h, m] = t.split(':').map(Number);
  return h * 60 + m;
}

// dakika -> 'HH:MM'
function dakikayaSaat(dk) {
  const h = String(Math.floor(dk / 60)).padStart(2, '0');
  const m = String(dk % 60).padStart(2, '0');
  return `${h}:${m}`;
}

// Bir çalışma bloğundan slot başlangıçlarını üretir, molayı dışlar.
function slotUret(blok) {
  const bas = saateDakika(blok.baslangic_saati);
  const bit = saateDakika(blok.bitis_saati);
  const sure = Number(blok.slot_suresi_dakika) || 0;
  if (!sure || bas == null || bit == null) return [];
  const molaBas = saateDakika(blok.mola_baslangic);
  const molaBit = saateDakika(blok.mola_bitis);

  const slotlar = [];
  for (let t = bas; t + sure <= bit; t += sure) {
    // Mola ile çakışan slotları atla
    if (molaBas != null && molaBit != null && t < molaBit && t + sure > molaBas) continue;
    slotlar.push(dakikayaSaat(t));
  }
  return slotlar;
}

// Bir doktorun belirli tarihteki müsait slotlarını döndürür.
async function musaitSlotlar(doktorId, tarih) {
  const gun = isoHaftaninGunu(tarih);

  // 1) O gün tatilde mi?
  const [tatil] = await pool.query(
    `SELECT 1 FROM doktor_tatil
      WHERE doktor_id = ? AND ? BETWEEN baslangic_tarihi AND bitis_tarihi
      LIMIT 1`,
    [doktorId, tarih]
  );
  if (tatil.length) return [];

  // 2) O günün çalışma blokları
  const [bloklar] = await pool.query(
    `SELECT baslangic_saati, bitis_saati, slot_suresi_dakika, mola_baslangic, mola_bitis
       FROM calisma_saatleri
      WHERE doktor_id = ? AND haftanin_gunu = ? AND aktif = 1`,
    [doktorId, gun]
  );
  if (!bloklar.length) return [];

  // 3) Tüm olası slotlar
  let tumSlotlar = [];
  for (const b of bloklar) tumSlotlar = tumSlotlar.concat(slotUret(b));

  // 4) Dolu slotları çıkar (iptal hariç)
  const [dolu] = await pool.query(
    `SELECT TIME_FORMAT(randevu_saati, '%H:%i') AS saat
       FROM randevular
      WHERE doktor_id = ? AND randevu_tarihi = ? AND durum <> 'iptal'`,
    [doktorId, tarih]
  );
  const doluSet = new Set(dolu.map((r) => r.saat));

  // 5) Bugünse geçmiş saatleri çıkar
  const bugun = new Date().toISOString().slice(0, 10);
  let esik = -1;
  if (tarih === bugun) {
    const now = new Date();
    esik = now.getHours() * 60 + now.getMinutes();
  }

  return tumSlotlar.filter((s) => !doluSet.has(s) && saateDakika(s) > esik);
}

// --- Endpoint'ler ---------------------------------------------------

// GET /api/randevu/ara?sehir=İstanbul&brans_id=...&tarih=2026-06-10
// (brans_id yerine uzmanlik=Ortodonti de gönderilebilir)
// Ekran 2: klinik adı + doktor (unvan/uzmanlık) + ortalama puan + müsaitlik.
router.get('/ara', async (req, res, next) => {
  try {
    const { sehir, brans_id, uzmanlik, tarih } = req.query;
    if (!tarih) return res.status(400).json({ hata: 'tarih zorunludur (YYYY-MM-DD)' });

    const params = [];
    let where = `WHERE d.doktor_status = 1 AND k.aktif = 1 AND k.onaylandi = 1`;
    if (sehir) {
      where += ` AND k.sehir = ?`;
      params.push(sehir);
    }
    if (brans_id) {
      where += ` AND d.brans_id = ?`;
      params.push(brans_id);
    } else if (uzmanlik) {
      where += ` AND d.uzmanlik = ?`;
      params.push(uzmanlik);
    }

    const gun = isoHaftaninGunu(tarih);
    params.push(gun, tarih);

    // O gün çalışan (calisma_saatleri var) ve o gün tatilde olmayan doktorlar
    const [rows] = await pool.query(
      `SELECT
          d.doktor_id,
          d.ad_soyad,
          d.unvan,
          d.uzmanlik,
          d.doktor_gorsel,
          k.klinik_id,
          k.ad        AS klinik_ad,
          k.sehir,
          k.ilce,
          vp.ortalama_puan,
          vp.puan_sayisi
       FROM doktorlar d
       JOIN klinikler k ON k.klinik_id = d.klinik_id
       LEFT JOIN v_doktor_puan vp ON vp.doktor_id = d.doktor_id
       ${where}
         AND EXISTS (
           SELECT 1 FROM calisma_saatleri cs
            WHERE cs.doktor_id = d.doktor_id AND cs.haftanin_gunu = ? AND cs.aktif = 1
         )
         AND NOT EXISTS (
           SELECT 1 FROM doktor_tatil dt
            WHERE dt.doktor_id = d.doktor_id
              AND ? BETWEEN dt.baslangic_tarihi AND dt.bitis_tarihi
         )
       ORDER BY vp.ortalama_puan DESC, vp.puan_sayisi DESC`,
      params
    );

    // Her doktor için müsait slot sayısı ve en erken saat
    const sonuc = [];
    for (const d of rows) {
      const slotlar = await musaitSlotlar(d.doktor_id, tarih);
      sonuc.push({
        doktor_id: d.doktor_id,
        ad_soyad: d.ad_soyad,
        unvan: d.unvan,
        uzmanlik: d.uzmanlik,
        gorsel: d.doktor_gorsel,
        klinik: { klinik_id: d.klinik_id, ad: d.klinik_ad, sehir: d.sehir, ilce: d.ilce },
        ortalama_puan: d.ortalama_puan,
        puan_sayisi: d.puan_sayisi,
        musait_slot_sayisi: slotlar.length,
        en_erken_saat: slotlar[0] || null,
      });
    }

    res.json({ tarih, adet: sonuc.length, sonuclar: sonuc });
  } catch (e) {
    next(e);
  }
});

// GET /api/randevu/slotlar?doktor_id=...&tarih=2026-06-10
// Seçilen doktorun o tarihteki boş saatleri (doktora tıklanınca).
router.get('/slotlar', async (req, res, next) => {
  try {
    const { doktor_id, tarih } = req.query;
    if (!doktor_id || !tarih)
      return res.status(400).json({ hata: 'doktor_id ve tarih zorunludur' });
    const slotlar = await musaitSlotlar(doktor_id, tarih);
    res.json({ doktor_id, tarih, slotlar });
  } catch (e) {
    next(e);
  }
});

module.exports = router;
