// gen-mock-v3-final.js
// 🚀 API Mock Server Generator — FINAL STABLE VERSION
// Fitur: auto-reload JSON, upload via POST /generate, aman dari error startup

const fs = require('fs');
const express = require('express');
const bodyParser = require('body-parser');

// === Konfigurasi dasar ===
const SAMPLE_FILE = process.env.SAMPLE || './sample.json';
const PORT = process.env.PORT || 3000;

const app = express();
app.use(bodyParser.json());

let data = {};
let routes = [];

// === Helper: ubah nama key JSON jadi aman utk URL ===
function safeName(k) {
  return String(k).replace(/\s+/g, '-').toLowerCase();
}

// === Fungsi utama: generate route dari data JSON ===
function registerRoutes() {
  // ✅ Pastikan router sudah ada sebelum diakses
  if (!app._router || !app._router.stack) {
    console.log("⚠️ Router belum siap, skip clear stack dulu");
  } else {
    // ✅ Hapus hanya route mock lama
    app._router.stack = app._router.stack.filter(
      layer => !(layer.route && layer.route.path.startsWith('/mock/'))
    );
  }

  routes = [];

  // 🔁 Daftar semua key di JSON jadi endpoint
  Object.keys(data).forEach(key => {
    const route = `/mock/${safeName(key)}`;
    app.get(route, (req, res) => {
      const val = data[key];
      if (Array.isArray(val) && req.query.id) {
        const id = isNaN(req.query.id) ? req.query.id : Number(req.query.id);
        const found = val.find(x => x.id === id || x.id == req.query.id);
        return res.json(found || {});
      }
      res.json(val);
    });
    routes.push(route);
    console.log('✅ Registered', route);
  });
}

// === Fungsi untuk memuat data dari sample.json ===
function loadData() {
  try {
    const raw = fs.readFileSync(SAMPLE_FILE, 'utf8');
    data = JSON.parse(raw);
    console.log(`📦 Loaded ${SAMPLE_FILE}`);
    registerRoutes();
  } catch (e) {
    console.error('❌ Gagal baca/parse sample.json:', e.message);
    data = {};
  }
}

// === Pantau perubahan file JSON ===
fs.watch(SAMPLE_FILE, (eventType) => {
  if (eventType === 'change') {
    console.log('♻️ File changed, reloading...');
    loadData();
  }
});


// === Endpoint root: daftar endpoint mock aktif ===
app.get('/', (req, res) => {
  res.json({
    status: 'running',
    mockEndpoints: routes,
    hint: 'Gunakan POST /generate untuk kirim JSON baru.'
  });
});

// === Endpoint POST /generate: upload JSON baru ===
app.post('/generate', (req, res) => {
  const newData = req.body;
  if (typeof newData !== 'object' || Array.isArray(newData)) {
    return res.status(400).json({ error: 'Body harus berupa object JSON!' });
  }

  try {
    fs.writeFileSync(SAMPLE_FILE, JSON.stringify(newData, null, 2));
    data = newData;
    registerRoutes();
    res.json({
      success: true,
      mockEndpoints: routes,
      message: 'Mock API baru berhasil dibuat!'
    });
    console.log('✨ Generated new mock API set from POST /generate');
  } catch (e) {
    console.error('❌ Gagal tulis file:', e.message);
    res.status(500).json({ error: 'Gagal generate mock' });
  }
});

// === Jalankan server ===
loadData();
app.listen(PORT, () => {
  console.log(`🚀 Mock server running at http://localhost:${PORT}`);
  console.log(`📁 Watching ${SAMPLE_FILE} for changes...`);
});
