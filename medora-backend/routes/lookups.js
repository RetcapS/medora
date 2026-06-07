// Ekran 1 dropdown verileri: Şehir Seçiniz / Branş Seçiniz
const express = require('express');
const pool = require('../db');

// GET /api/sehirler
// Aktif klinik ve doktorların bulunduğu şehirler (alfabetik, tekilleştirilmiş)
const sehirler = express.Router();
sehirler.get('/', async (req, res, next) => {
  try {
    const [rows] = await pool.query(
      `SELECT DISTINCT sehir
         FROM klinikler
        WHERE aktif = 1 AND sehir IS NOT NULL AND sehir <> ''
        ORDER BY sehir`
    );
    res.json(rows.map((r) => r.sehir));
  } catch (e) {
    next(e);
  }
});

// GET /api/branslar
// Aktif branşlar (Kardiyoloji, Ortodonti, ...)
const branslar = express.Router();
branslar.get('/', async (req, res, next) => {
  try {
    const [rows] = await pool.query(
      `SELECT brans_id, ad, slug
         FROM branslar
        WHERE aktif = 1
        ORDER BY ad`
    );
    res.json(rows);
  } catch (e) {
    next(e);
  }
});

module.exports = { sehirler, branslar };
