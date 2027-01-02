// Foto disimpan di Firestore karena Firebase Storage butuh paket berbayar.
// shortcut: maksimal 700 KB per foto (batas dokumen Firestore 1 MB), pindah ke Storage kalau project sudah paket Blaze
import express from 'express';
import { getDb } from './firebase.js';
import { masuk } from './akun.js';
import { Gagal, idDokumen } from './aturan.js';

export const foto = express.Router();
const MAKS = 700 * 1024;
const MAKS_PER_AKUN = 300;

// Dikenali dari isinya, bukan dari nama berkas atau header kiriman.
function tipeGambar(b) {
  if (b.subarray(0, 3).equals(Buffer.from([0xff, 0xd8, 0xff]))) return 'image/jpeg';
  if (b.subarray(0, 8).equals(Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]))) return 'image/png';
  if (b.toString('latin1', 0, 4) === 'RIFF' && b.toString('latin1', 8, 12) === 'WEBP') return 'image/webp';
  throw new Gagal(400, 'Foto harus JPG, PNG, atau WebP.');
}

foto.post('/', masuk, express.raw({ type: () => true, limit: MAKS }), async (req, res) => {
  if (!Buffer.isBuffer(req.body) || !req.body.length) throw new Gagal(400, 'Fotonya kosong.');
  const tipe = tipeGambar(req.body);
  const koleksi = getDb().collection('foto');
  const { uid } = req.user;
  if ((await koleksi.where('uid', '==', uid).count().get()).data().count >= MAKS_PER_AKUN) throw new Gagal(429, 'Fotomu sudah terlalu banyak.');
  const { id } = await koleksi.add({ uid, tipe, isi: req.body, pada: Date.now() });
  res.status(201).json({ url: `/api/foto/${id}` });
});

foto.get('/:id', async (req, res, next) => {
  const f = (await getDb().doc(`foto/${idDokumen(req.params.id, 'Foto')}`).get()).data();
  if (!f) throw new Gagal(404, 'Foto nggak ketemu.');
  if (f.rahasia) {
    req.foto = f;
    return next();
  }
  res.set({ 'Content-Type': f.tipe, 'Cache-Control': 'public, max-age=31536000, immutable', 'X-Content-Type-Options': 'nosniff' });
  res.send(f.isi);
}, masuk, async (req, res) => {
  // Foto KTP: cuma pemiliknya dan tim Senada.
  const { uid, tipe, isi } = req.foto;
  const { uid: aku } = req.user;
  if (uid !== aku && (await getDb().doc(`staf/${aku}`).get()).data()?.panel !== 'senada') throw new Gagal(404, 'Foto nggak ketemu.');
  res.set({ 'Content-Type': tipe, 'Cache-Control': 'private, no-store', 'X-Content-Type-Options': 'nosniff' });
  res.send(isi);
});
