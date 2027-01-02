// Update realtime: setiap tulisan ke Firestore dikabarkan ke satu Durable Object, lalu diteruskan ke aplikasi yang tersambung.
// Yang dikirim cuma nama koleksinya. Isinya tetap diambil lewat endpoint biasa, jadi aturan aksesnya satu.
// Perubahan dari luar backend (mis. lewat Firebase Console) nggak ikut dikabarkan.
import { DurableObject, env, waitUntil } from 'cloudflare:workers';
import { getDb, setelahTulis } from './firestore.js';
import { token } from './akun.js';
import { ambilTokenDari, mintaToken } from './google.js';
import { kirimAntrean } from './push.js';

const tim = (k) => k.staf?.panel === 'senada';
const studio = (k, id) => Boolean(k.staf?.studioIds?.includes(id));
const milik = (k, d) => tim(k) || Boolean(k.uid && d.uid === k.uid) || studio(k, d.studioId);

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

// Satu objek untuk semua sambungan: menyala 24 jam pun masih muat di jatah gratis Durable Object.
// shortcut: pecah per studio kalau yang tersambung bersamaan sudah ribuan
const siaran = () => env.SIARAN.getByName('semua');
ambilTokenDari(() => siaran().tokenGoogle());

async function kabarkan(perubahan) {
  const daftar = [];
  for (const { path, data, lengkap } of perubahan) {
    const [koleksi, id, ...anak] = path.split('/');
    if (anak.length || !(koleksi in UNTUK || koleksi === 'push')) continue;
    // Perubahan sebagian tanpa dibaca dulu: pemiliknya belum diketahui.
    const { uid, studioId, studioIds } = (!lengkap && UNTUK[koleksi] === milik ? (await getDb().doc(path).get()).data() : data) ?? {};
    daftar.push({ koleksi, id, data: { uid, studioId, studioIds } });
  }
  if (daftar.length) await siaran().siarkan(daftar);
}
setelahTulis((perubahan) => waitUntil(kabarkan(perubahan).catch((err) => console.error('Siaran:', err.message))));

// Tanpa login tetap boleh, tapi cuma mendapat perubahan yang memang terbuka untuk umum.
export async function langsung(request) {
  const uid = request.headers.has('authorization') ? (await token({ get: (nama) => request.headers.get(nama) })).uid : null;
  const staf = uid ? (await getDb().doc(`staf/${uid}`).get()).data() : undefined;
  return siaran().fetch('https://siaran/', { method: 'POST', body: JSON.stringify({ uid, staf }) });
}

export class Siaran extends DurableObject {
  klien = new Set();
  teks = new TextEncoder();

  async fetch(request) {
    const k = await request.json();
    const body = new ReadableStream({
      start: (kirim) => {
        k.kirim = kirim;
        this.klien.add(k);
        this.tulis(k, ': tersambung\n\n');
      },
      cancel: () => this.lepas(k),
    });
    this.detak ??= setInterval(() => this.klien.forEach((x) => this.tulis(x, ': hidup\n\n')), 25e3);
    return new Response(body, { headers: { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-cache' } });
  }

  // Satu token untuk semua isolate. Disimpan, supaya tetap ada setelah objek ini tidur.
  async tokenGoogle() {
    const lama = await this.ctx.storage.get('token');
    if (lama?.sampai > Date.now()) return lama;
    const baru = await mintaToken();
    await this.ctx.storage.put('token', baru);
    return baru;
  }

  async siarkan(daftar) {
    for (const k of this.klien) {
      const kena = new Set(daftar.filter((d) => UNTUK[d.koleksi]?.(k, d.data, d.id)).map((d) => d.koleksi));
      for (const koleksi of kena) this.tulis(k, `data: ${koleksi}\n\n`);
      // Aksesnya dihitung waktu menyambung, jadi yang perannya berubah harus menyambung ulang.
      if (k.uid && daftar.some((d) => d.koleksi === 'staf' && d.id === k.uid)) this.lepas(k);
    }
    // Lewat alarm, supaya push punya jatah permintaan sendiri dan diulang otomatis kalau gagal.
    if (daftar.some((d) => d.koleksi === 'push')) await this.ctx.storage.setAlarm(Date.now());
  }

  async alarm() {
    if (await kirimAntrean()) await this.ctx.storage.setAlarm(Date.now());
  }

  tulis(k, teks) {
    try {
      k.kirim.enqueue(this.teks.encode(teks));
    } catch {
      this.lepas(k);
    }
  }

  lepas(k) {
    this.klien.delete(k);
    try {
      k.kirim.close();
    } catch { /* sudah tertutup */ }
    if (this.klien.size === 0) {
      clearInterval(this.detak);
      this.detak = undefined;
    }
  }
}
