// Ekran 1 - "Popüler Klinikler" kartları
const express = require('express');
const pool = require('../db');

const router = express.Router();

// GET /api/klinikler/populer?sehir=İstanbul&lat=41.01&lng=28.97&limit=10
// Puana göre sıralı popüler klinikler. lat/lng verilirse mesafe (km) hesaplanır.
router.get('/populer', async (req, res, next) => {
  try {
    const { sehir, lat, lng } = req.query;
    const limit = Math.min(Number(req.query.limit) || 10, 50);

    const hasGeo = lat !== undefined && lng !== undefined && lat !== '' && lng !== '';
    const params = [];

    // Haversine ile km cinsinden mesafe (lat/lng yoksa NULL)
    const mesafeSelect = hasGeo
      ? `ROUND(
           6371 * ACOS(
             LEAST(1, COS(RADIANS(?)) * COS(RADIANS(k.enlem)) *
             COS(RADIANS(k.boylam) - RADIANS(?)) +
             SIN(RADIANS(?)) * SIN(RADIANS(k.enlem)))
           ), 1)`
      : `NULL`;
    if (hasGeo) params.push(Number(lat), Number(lng), Number(lat));

    let where = `WHERE k.aktif = 1 AND k.onaylandi = 1`;
    if (sehir) {
      where += ` AND k.sehir = ?`;
      params.push(sehir);
    }
    params.push(limit);

    const [rows] = await pool.query(
      `SELECT
          k.klinik_id,
          k.ad,
          k.sehir,
          k.ilce,
          k.klinik_gorsel,
          k.enlem,
          k.boylam,
          vp.ortalama_puan,
          vp.puan_sayisi,
          ${mesafeSelect} AS mesafe_km
       FROM klinikler k
       LEFT JOIN v_klinik_puan vp ON vp.klinik_id = k.klinik_id
       ${where}
       ORDER BY vp.ortalama_puan DESC, vp.puan_sayisi DESC
       LIMIT ?`,
      params
    );

    res.json(rows);
  } catch (e) {
    next(e);
  }
});

module.exports = router;
