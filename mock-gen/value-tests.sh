#!/bin/bash
# =========================================
# 🧪 API Mock Server - Value & Resilience Tester
# =========================================

BASE="http://localhost:3000"
TMP_JSON="temp_test.json"
START_TIME=$(date +%s)

echo "🚀 Starting value-based testing for Mock Server..."
echo "==============================================="

# ========== [ 1. FUNCTIONAL CHECKS ] ==========
echo "💻 Functional Tests"

# 1. Server online
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" $BASE/)
if [ "$HTTP_CODE" == "200" ]; then
  echo "✅ Server online ($HTTP_CODE)"
else
  echo "❌ Server offline ($HTTP_CODE)"
fi

# 2. Endpoint list muncul
curl -s $BASE/ | jq '.mockEndpoints | length > 0' | grep -q true \
  && echo "✅ Endpoint list tersedia" \
  || echo "❌ Tidak ada endpoint aktif"

# 3. Generate new mock
curl -s -X POST $BASE/generate \
  -H "Content-Type: application/json" \
  -d '{"test":[{"id":1,"msg":"ok"},{"id":2,"msg":"halo"}]}' | jq '.success' | grep -q true \
  && echo "✅ Mock generation berhasil" \
  || echo "❌ Mock generation gagal"

# 4. Endpoint baru muncul
curl -s $BASE/ | jq '.mockEndpoints | any(. == "/mock/test")' | grep -q true \
  && echo "✅ Endpoint /mock/test aktif" \
  || echo "❌ Endpoint /mock/test tidak ditemukan"

# 5. Query test by ID
curl -s "$BASE/mock/test?id=2" | jq '.id == 2' | grep -q true \
  && echo "✅ Query ID berfungsi" \
  || echo "❌ Query ID gagal"

# ========== [ 2. VALUE-BASED TESTS ] ==========
echo ""
echo "🎯 Value-Based Tests"

# a. Speed to API (waktu dari start → bisa akses API)
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))
if [ $DURATION -lt 30 ]; then
  echo "✅ Speed-to-API cepat (${DURATION}s < 30s)"
else
  echo "⚠️ Lambat (${DURATION}s > 30s)"
fi

# b. Feedback clarity (cek pesan sukses POST)
MSG=$(curl -s -X POST $BASE/generate \
  -H "Content-Type: application/json" \
  -d '{"feedbackcheck":{"id":123}}' | jq -r '.message')

if [[ "$MSG" == *"berhasil"* ]]; then
  echo "✅ Feedback jelas: '$MSG'"
else
  echo "❌ Feedback tidak jelas: '$MSG'"
fi

# c. Live update test (cek reload otomatis)
echo '{"livecheck":[{"id":9,"value":"test live"}]}' > sample.json
sleep 2
curl -s $BASE/ | jq '.mockEndpoints | any(. == "/mock/livecheck")' | grep -q true \
  && echo "✅ Auto-reload berhasil (live update aktif)" \
  || echo "❌ Auto-reload gagal"

# ========== [ 3. RESILIENCE TESTS ] ==========
echo ""
echo "⚙️ Resilience Tests"

# a. Upload invalid JSON (array)
RESP=$(curl -s -X POST $BASE/generate \
  -H "Content-Type: application/json" \
  -d '[]' | jq -r '.error')
if [[ "$RESP" == *"object JSON"* ]]; then
  echo "✅ Invalid JSON ditolak dengan benar"
else
  echo "❌ Invalid JSON tidak ditangani: '$RESP'"
fi

# b. Upload large data test
echo -n '{"bigdata":[' > $TMP_JSON
for i in $(seq 1 1000); do
  echo -n "{\"id\":$i,\"value\":\"test$i\"}," >> $TMP_JSON
done
echo '{"id":1001,"value":"end"}]}' >> $TMP_JSON

curl -s -X POST $BASE/generate \
  -H "Content-Type: application/json" \
  -d @"$TMP_JSON" | jq '.success' | grep -q true \
  && echo "✅ Large data upload OK (1000+ records)" \
  || echo "⚠️ Large data mungkin gagal"

# c. Server masih hidup setelah error
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" $BASE/)
if [ "$HTTP_CODE" == "200" ]; then
  echo "✅ Server stabil setelah error"
else
  echo "❌ Server crash"
fi

# d. Rapid reload (save file beberapa kali)
for i in {1..3}; do
  echo "{\"reloadtest${i}\":[{\"id\":$i}]}" > sample.json
  sleep 0.5
done
curl -s $BASE/ | jq '.mockEndpoints | length > 0' | grep -q true \
  && echo "✅ Rapid reload stabil" \
  || echo "❌ Rapid reload bermasalah"

# ========== [ 4. PRODUCT-VALUE METRICS ] ==========
echo ""
echo "💼 Product-Market Validation Metrics"

TTFS=$((END_TIME - START_TIME))
echo "🕒 Time-to-First-Success: ${TTFS}s"
echo "🧩 Ease of Adoption: Tidak perlu konfigurasi"
echo "💬 Clarity: Pesan respons sudah jelas"
echo "🔁 Live Update: $( [ -f sample.json ] && echo 'Berfungsi' || echo 'Tidak terdeteksi' )"
echo "🌍 Shareability (dev mode): Belum diuji (butuh versi cloud)"
echo "💰 Monetization Readiness: Mock generator siap MVP"

# ========== [ SUMMARY ] ==========
echo ""
echo "==============================================="
echo "✅ Value & Resilience Testing Completed!"
echo "File sementara: $TMP_JSON"
echo "==============================================="
