// MySQL bağlantı havuzu (mysql2 / promise API)
const mysql = require('mysql2/promise');
require('dotenv').config();

const pool = mysql.createPool({
  host: process.env.DB_HOST || '127.0.0.1',
  port: Number(process.env.DB_PORT) || 3306,
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'medora',
  waitForConnections: true,
  connectionLimit: Number(process.env.DB_CONNECTION_LIMIT) || 10,
  queueLimit: 0,
  charset: 'utf8mb4_unicode_ci',
  timezone: '+03:00',
  dateStrings: true, // DATE/TIME alanlarını string olarak döndür (mobil için kolay)
});

module.exports = pool;
