import { getDb } from './firebase.js';
import { Gagal, idDokumen } from './aturan.js';

const aman = (s) => String(s).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

// Halaman dari tombol Bagikan. Tombolnya membuka studio itu di aplikasi.
// shortcut: lewat skema senada://, ganti ke App Links kalau domain dan kunci rilisnya sudah tetap
export async function bagikan(req, res) {
  const id = idDokumen(req.params.id, 'Studio');
  const s = (await getDb().doc(`studios/${id}`).get()).data();
  if (!s) throw new Gagal(404, 'Studio nggak ketemu.');
  const nama = aman(s.nama);
  const tempat = aman(`${s.area}, ${s.kota}`);
  res.type('html').send(`<!DOCTYPE html>
<html lang="id">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${nama} · Senada Studio</title>
<meta property="og:title" content="${nama}">
<meta property="og:description" content="Booking studio musik di ${tempat}">
<body style="font-family: system-ui, sans-serif; max-width: 28rem; margin: 20vh auto; padding: 0 1.25rem; line-height: 1.5">
<h1 style="margin: 0">${nama}</h1>
<p>${tempat}</p>
<p><a href="senada://buka/studio/${encodeURIComponent(id)}" style="display: block; padding: .9rem; border-radius: .75rem; background: #111; color: #fff; text-align: center; text-decoration: none">Buka di aplikasi Senada</a></p>
<p>Belum terbuka? Pasang dulu aplikasi Senada Studio di ponsel ini.</p>
</body>
</html>`);
}
