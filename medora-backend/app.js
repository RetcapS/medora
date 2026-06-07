// Medora backend - Express uygulaması
// Kapsam: mobil "Ana Sayfa" ve "Randevu Arama Sonuçları" ekranları
const express = require('express');
const cors = require('cors');
require('dotenv').config();

const lookups = require('./routes/lookups');
const klinikler = require('./routes/klinikler');
const randevu = require('./routes/randevu');

const app = express();
app.use(cors());
app.use(express.json());

// Sağlık kontrolü
app.get('/api/health', (req, res) => res.json({ ok: true, service: 'medora-backend' }));

// Ekran 1 (Ana Sayfa) dropdown'ları
app.use('/api/sehirler', lookups.sehirler);
app.use('/api/branslar', lookups.branslar);

// Ekran 1 - Popüler Klinikler kartları
app.use('/api/klinikler', klinikler);

// Ekran 1 "Randevu Ara" -> Ekran 2 sonuç listesi
app.use('/api/randevu', randevu);

// 404
app.use((req, res) => res.status(404).json({ hata: 'Bulunamadı' }));

// Genel hata yakalayıcı
app.use((err, req, res, next) => {
  console.error(err);
  res.status(500).json({ hata: 'Sunucu hatası' });
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`Medora backend http://localhost:${PORT}`));

module.exports = app;
