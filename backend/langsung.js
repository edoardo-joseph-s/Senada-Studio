// Update realtime: Firestore memberi tahu server, server memberi tahu aplikasi bagian mana yang berubah.
// Yang dikirim cuma nama koleksinya. Isinya tetap diambil lewat endpoint biasa, jadi aturan aksesnya satu.
import { getDb } from './firebase.js';
import { token } from './akun.js';

const klien = new Set();
const tim = (k) => k.staf?.panel === 'senada';
const studio = (k, id) => Boolean(k.staf?.studioIds?.includes(id));
const milik = (k, d) => tim(k) || (k.uid && d.uid === k.uid) || studio(k, d.studioId);

// Siapa yang perlu tahu kalau sebuah dokumen berubah.
const UNTUK = {
  studios: () => true,
  slots: () => true,
  konten: () => true,
  ulasan: () => true,
  bookings: milik,
  percakapan: milik,
  pencairan: milik,
  pendaftaran: milik,
  rekening: (k, _d, id) => tim(k) || studio(k, id),
  users: (k, _d, id) => tim(k) || k.uid === id,
  staf: (k, d, id) => tim(k) || k.uid === id || Boolean(d.studioIds?.some((s) => studio(k, s))),
  log: tim,
};

// shortcut: membaca seluruh koleksi sekali tiap server menyala, batasi per tanggal kalau bookingnya sudah puluhan ribu
export function pantau() {
  for (const [koleksi, untuk] of Object.entries(UNTUK)) {
    const ref = getDb().collection(koleksi);
    const mulai = () => {
      let awal = true;
      (koleksi === 'log' ? ref.orderBy('pada', 'desc').limit(1) : ref).onSnapshot((snap) => {
        const berubah = snap.docChanges();
        if (!awal) {
          for (const k of klien) if (berubah.some(({ doc }) => untuk(k, doc.data(), doc.id))) k.res.write(`data: ${koleksi}\n\n`);
          // Aksesnya dihitung waktu menyambung, jadi yang perannya berubah harus menyambung ulang.
          if (koleksi === 'staf') for (const k of klien) if (berubah.some(({ doc }) => doc.id === k.uid)) k.res.end();
        }
        awal = false;
      }, (err) => {
        console.error(`Pantau ${koleksi}:`, err.message);
        setTimeout(mulai, 5000);
      });
    };
    mulai();
  }
  setInterval(() => klien.forEach((k) => k.res.write(': hidup\n\n')), 25e3).unref();
}

// Tanpa login tetap boleh, tapi cuma mendapat perubahan yang memang terbuka untuk umum.
export async function langsung(req, res) {
  const uid = req.get('authorization') ? (await token(req)).uid : null;
  const staf = uid ? (await getDb().doc(`staf/${uid}`).get()).data() : undefined;
  res.set({ 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-cache', 'X-Accel-Buffering': 'no' });
  res.write(': tersambung\n\n');
  const k = { uid, staf, res };
  klien.add(k);
  res.on('close', () => klien.delete(k));
}
