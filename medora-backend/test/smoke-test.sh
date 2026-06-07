#!/usr/bin/env bash
# Basit duman testi (sunucu çalışırken: npm start)
# Kullanım:  bash test/smoke-test.sh   (tarih bugünden 2 gün sonrası alınır)
set -e
HOST="${HOST:-http://localhost:3000}"
TARIH=$(date -d "+2 days" +%F 2>/dev/null || date -v+2d +%F)   # Linux / macOS

echo "== /api/health =="            ; curl -s "$HOST/api/health" ; echo
echo "== /api/sehirler =="          ; curl -s "$HOST/api/sehirler" ; echo
echo "== /api/branslar =="          ; curl -s "$HOST/api/branslar" ; echo
echo "== /api/klinikler/populer ==" ; curl -s "$HOST/api/klinikler/populer?sehir=İstanbul&lat=40.99&lng=29.03" ; echo
echo "== /api/randevu/ara =="       ; curl -s "$HOST/api/randevu/ara?sehir=İstanbul&uzmanlik=Ortodonti&tarih=$TARIH" ; echo
echo "== /api/randevu/slotlar =="   ; curl -s "$HOST/api/randevu/slotlar?doktor_id=aaaaaaa1-0000-0000-0000-000000000001&tarih=$TARIH" ; echo
echo "Bitti."
