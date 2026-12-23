// Tek seferlik: Ayşe Kocabaş'ın LGS deneme ve takip verilerini okur (salt okunur).
const admin = require('firebase-admin');
const fs = require('fs');
(async () => {
  let app;
  for (const k of ['k1.json', 'k2.json']) {
    try {
      const a = admin.initializeApp({ credential: admin.credential.cert(JSON.parse(fs.readFileSync(k))) }, k);
      await a.firestore().collection('students').limit(1).get();
      app = a; console.log('anahtar ok', k); break;
    } catch (e) { console.log('anahtar olmadı', k, e.code || e.message); }
  }
  if (!app) process.exit(1);
  const db = app.firestore();
  const conv = (v) => {
    if (v && typeof v.toDate === 'function') return v.toDate().toISOString();
    if (Array.isArray(v)) return v.map(conv);
    if (v && typeof v === 'object') { const o = {}; for (const [k, x] of Object.entries(v)) o[k] = conv(x); return o; }
    return v;
  };
  const out = { ogrenciler: [] };
  const ss = await db.collection('students').get();
  for (const d of ss.docs) {
    const m = d.data();
    const ad = String(m.name || m.ad || '');
    if (!/ay[sş]e/i.test(ad)) continue;
    const o = { id: d.id, veri: conv(m), alt: {} };
    for (const c of ['lgsDenemeleri', 'soruGirisleri', 'homeworks', 'okulSinavlari', 'testResults']) {
      const q = await d.ref.collection(c).get();
      o.alt[c] = q.docs.map((x) => ({ id: x.id, ...conv(x.data()) }));
    }
    out.ogrenciler.push(o);
  }
  fs.writeFileSync('cikti.json', JSON.stringify(out));
  console.log('öğrenci', out.ogrenciler.length, out.ogrenciler.map((o) => o.alt.lgsDenemeleri.length));
})();
