// gen-mock.js
const fs = require('fs');
const express = require('express');

const SAMPLE_FILE = process.env.SAMPLE || './sample.json';
const PORT = process.env.PORT || 3000;

function safeName(k) {
  return String(k).replace(/\s+/g, '-').toLowerCase();
}

// baca file JSON
let data;
try {
  const raw = fs.readFileSync(SAMPLE_FILE, 'utf8');
  data = JSON.parse(raw);
} catch (e) {
  console.error('Gagal baca/parse sample.json:', e.message);
  process.exit(1);
}

const app = express();

// buat route /mock/<key> untuk setiap top-level key
Object.keys(data).forEach(key => {
  const route = `/mock/${safeName(key)}`;
  app.get(route, (req, res) => {
    // optional: support query ?id=1 untuk array lookup
    const val = data[key];
    if (Array.isArray(val) && req.query.id) {
      const id = isNaN(req.query.id) ? req.query.id : Number(req.query.id);
      const found = val.find(x => x.id === id || x.id == req.query.id);
      return res.json(found || {});
    }
    res.json(val);
  });
  console.log('Registered', route);
});

// root: list semua endpoint
app.get('/', (req, res) => {
  const routes = Object.keys(data).map(k => `/mock/${safeName(k)}`);
  res.json({mockEndpoints: routes});
});

app.listen(PORT, () => {
  console.log(`Mock server running at http://localhost:${PORT}`);
});
