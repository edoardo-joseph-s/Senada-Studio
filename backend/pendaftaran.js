// Pendaftaran studio mitra: diisi pemilik, diperiksa tim Senada, lalu jadi studio.
import { randomUUID } from 'node:crypto';
import express from 'express';
import { buatAkun, masuk } from './akun.js';
import { bacaAturan } from './booking.js';
import { Gagal, cekRekening, idDokumen, pilihan, teks } from './aturan.js';
import { getDb } from './firebase.js';
import { email, kabari } from './kabar.js';
import { bacaPilihan, cekProfil, cekRoom } from './studio.js';

export const pendaftaran = express.Router();
const koleksi = () => getDb().collection('pendaftaran');
const ref = (id) => koleksi().doc(id);
const MIN_FOTO = 6;
const BISA_DIISI = ['draft', 'perlu_perbaikan'];
const AWAL = { nama: '', tentang: '', alamat: '', area: '', kota: '', whatsapp: '', jamBuka: null, kategori: [], fasilitas: [], rooms: [], foto: [], fotoKtp: null, rekening: null, lat: null, lng: null };
const baru = (uid, surel, pengelola, nama = '') => ({ ...AWAL, uid, email: surel, pengelola, nama, status: 'draft', perbaikan: [], pesan: '', dicek: [], studioId: null, dibuat: Date.now(), diajukanPada: null, diperiksaPada: null });

const urut = (snap) => snap.docs.map((d) => ({ id: d.id, ...d.data() })).sort((a, b) => b.dibuat - a.dibuat);
export const daftarPendaftaran = async () => urut(await koleksi().get());

pendaftaran.get('/', masuk, async (req, res) => res.json(urut(await koleksi().where('uid', '==', req.user.uid).get())));

// Mitra perlu tahu komisinya sebelum mendaftar. Di endpoint umum komisinya tidak ikut dikirim.
pendaftaran.get('/aturan', masuk, async (_req, res) => res.json(await bacaAturan()));

pendaftaran.post('/', masuk, async (req, res) => {
  const { uid, email: surel, nama } = req.user;
  const staf = (await getDb().doc(`staf/${uid}`).get()).data();
  if (staf && staf.peran !== 'pemilik') throw new Gagal(409, 'Akun ini sudah dipakai di panel.');
  const lama = urut(await koleksi().where('uid', '==', uid).get()).find((p) => !['disetujui', 'ditolak'].includes(p.status));
  if (lama) return res.json(lama);
  const isi = baru(uid, surel, nama);
  const { id } = await koleksi().add(isi);
  res.status(201).json({ id, ...isi });
});

function koordinat(nilai, nama, min, maks) {
  if (!Number.isFinite(nilai) || nilai < min || nilai > maks) throw new Gagal(400, `${nama} belum benar.`);
  return nilai;
}

// Draft boleh belum lengkap, jadi yang kosong dilewati. Kelengkapannya dicek waktu diajukan.
async function bersihkan(isi) {
  const pil = await bacaPilihan();
  const terisi = Object.fromEntries(Object.entries(isi).filter(([, v]) => v !== '' && v !== null));
  const { nama, tentang, alamat, whatsapp, kategori, fasilitas, jamBuka, foto } = terisi;
  const u = { ...AWAL, ...cekProfil({ nama, tentang, alamat, whatsapp, kategori, fasilitas, jamBuka, foto }, pil) };
  if (terisi.pengelola) u.pengelola = teks(terisi.pengelola, 'Nama pengelola', 100);
  if (terisi.area) u.area = teks(terisi.area, 'Area', 50);
  if (terisi.kota) u.kota = pilihan(terisi.kota, 'Kota', pil.area);
  if (terisi.rooms) {
    if (!Array.isArray(terisi.rooms) || terisi.rooms.length > 20) throw new Gagal(400, 'Room harus berupa daftar.');
    u.rooms = terisi.rooms.map((r) => ({ id: /^[\w-]{1,36}$/.test(r?.id ?? '') ? r.id : randomUUID().slice(0, 8), alat: [], ...cekRoom(r, pil) }));
  }
  if (terisi.fotoKtp) u.fotoKtp = cekProfil({ foto: [terisi.fotoKtp] }, pil).foto[0];
  if (terisi.rekening) u.rekening = cekRekening(terisi.rekening);
  if (terisi.lat !== undefined || terisi.lng !== undefined) {
    u.lat = koordinat(terisi.lat, 'Garis lintang', -90, 90);
    u.lng = koordinat(terisi.lng, 'Garis bujur', -180, 180);
  }
  return u;
}

const kurang = (p) => [
  ['nama studio', p.nama], ['nama pengelola', p.pengelola], ['tentang studio', p.tentang], ['alamat', p.alamat], ['area', p.area], ['kota', p.kota], ['WhatsApp', p.whatsapp], ['jam buka', p.jamBuka],
  ['kategori', p.kategori.length], ['minimal 1 room', p.rooms.length], [`minimal ${MIN_FOTO} foto`, p.foto.length >= MIN_FOTO], ['foto KTP', p.fotoKtp], ['rekening', p.rekening],
].filter(([, ada]) => !ada).map(([apa]) => apa);

pendaftaran.put('/:id', masuk, async (req, res) => {
  const { ajukan, ...isi } = req.body ?? {};
  const u = await bersihkan(isi);
  const id = idDokumen(req.params.id, 'Pendaftaran');
  await getDb().runTransaction(async (t) => {
    const p = (await t.get(ref(id))).data();
    if (p?.uid !== req.user.uid) throw new Gagal(404, 'Pendaftaran nggak ketemu.');
    if (!BISA_DIISI.includes(p.status)) throw new Gagal(409, 'Pendaftaran ini lagi diperiksa, jadi belum bisa diubah.');
    const belum = ajukan === true ? kurang({ ...p, ...u }) : [];
    if (belum.length) throw new Gagal(400, `Masih kurang: ${belum.join(', ')}.`);
    if (u.fotoKtp) {
      const ktp = getDb().doc(u.fotoKtp.replace('/api/', ''));
      // Bukan fotonya sendiri berarti bisa menyembunyikan foto orang lain.
      if ((await t.get(ktp)).data()?.uid !== p.uid) throw new Gagal(400, 'Unggah foto KTP-nya dulu.');
      t.update(ktp, { rahasia: true });
    }
    t.update(ref(id), { ...u, ...(ajukan === true && { status: 'ditinjau', diajukanPada: Date.now(), perbaikan: [], pesan: '', dicek: [] }) });
    if (ajukan === true) kabari(t, 'tim/senada', `Pengajuan studio: ${u.nama}`, `${u.area}, ${u.kota}`);
  });
  res.json({ id, ...(await ref(id).get()).data() });
});

export async function undangStudio(nama, surel) {
  nama = teks(nama, 'Nama studio', 100);
  const { uid, email: ke } = await buatAkun(surel);
  const staf = (await getDb().doc(`staf/${uid}`).get()).data();
  if (staf && staf.peran !== 'pemilik') throw new Gagal(409, 'Akun ini sudah dipakai di panel.');
  const { id } = await koleksi().add(baru(uid, ke, '', nama));
  return { id, email: ke };
}

export async function periksaPendaftaran(id, { aksi, pesan, perbaikan = [], dicek }, oleh) {
  pilihan(aksi, 'Aksi', ['cek', 'setujui', 'perbaiki', 'tolak']);
  const pendek = (nilai, nama) => {
    if (!Array.isArray(nilai) || nilai.length > 10) throw new Gagal(400, `${nama} harus berupa daftar.`);
    return nilai.map((v) => teks(v, nama, 100));
  };
  pesan = teks(pesan, 'Pesan', 500, aksi === 'tolak');
  const db = getDb();
  return db.runTransaction(async (t) => {
    const p = (await t.get(ref(id))).data();
    if (p?.status !== 'ditinjau') throw new Gagal(409, 'Pendaftaran ini sudah diputuskan atau belum diajukan.');
    if (aksi === 'cek') return void t.update(ref(id), { dicek: pendek(dicek, 'Yang dicek') });
    const selesai = { pesan, diperiksaPada: Date.now(), diperiksaOleh: oleh };
    if (aksi !== 'setujui') {
      const status = aksi === 'tolak' ? 'ditolak' : 'perlu_perbaikan';
      t.update(ref(id), { ...selesai, status, perbaikan: aksi === 'tolak' ? [] : pendek(perbaikan, 'Perbaikan') });
      email(t, p.email, aksi === 'tolak' ? `Pendaftaran ${p.nama} belum bisa diterima` : `Ada yang perlu diperbaiki di pendaftaran ${p.nama}`, [...perbaikan, pesan].filter(Boolean).join('\n'));
      return;
    }
    const stafRef = db.doc(`staf/${p.uid}`);
    const staf = (await t.get(stafRef)).data();
    if (staf && staf.peran !== 'pemilik') throw new Gagal(409, 'Akun ini sudah dipakai di panel lain.');
    const studioRef = db.collection('studios').doc();
    const { nama, tentang, alamat, area, kota, whatsapp, jamBuka, kategori, fasilitas, rooms, foto, lat, lng, pengelola } = p;
    t.create(studioRef, {
      nama, tentang, alamat, area, kota, whatsapp, jamBuka, kategori, fasilitas, rooms, foto, lat, lng, pengelola,
      telepon: whatsapp, aturanStudio: [], rating: {}, aktif: true, alasanNonaktif: null, dibuat: Date.now(),
    });
    t.set(db.doc(`rekening/${studioRef.id}`), { ...p.rekening, status: 'cocok', alasan: null, lama: null, studioNama: nama, pengelola, diajukanPada: p.diajukanPada, diperiksa: { oleh, pada: Date.now() } });
    t.set(stafRef, { panel: 'studio', peran: 'pemilik', email: p.email, studioIds: [...(staf?.studioIds ?? []), studioRef.id] });
    t.update(ref(id), { ...selesai, status: 'disetujui', studioId: studioRef.id });
    kabari(t, `studios/${studioRef.id}`, 'Studio kamu sudah tampil', `${nama} sekarang bisa dipesan di aplikasi.`);
    email(t, p.email, `${nama} sudah disetujui`, 'Studio kamu sudah tampil di aplikasi Senada Studio. Buka panel buat mengatur jadwal dan room.');
    return { studioId: studioRef.id };
  });
}
