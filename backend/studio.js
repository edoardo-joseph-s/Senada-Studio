// Pemeriksaan isian studio, dipakai panel dan pendaftaran mitra.
import { cekFoto } from './akun.js';
import { Gagal, angka, pilihan, teks } from './aturan.js';
import { getDb } from './firebase.js';

export const daftarTeks = (nilai, nama, boleh) => {
  if (!Array.isArray(nilai) || nilai.length > 20) throw new Gagal(400, `${nama} harus berupa daftar.`);
  return [...new Set(nilai.map((v) => (boleh ? pilihan(v, nama, boleh) : teks(v, nama, 200))))];
};
export const bacaPilihan = async () => (await getDb().doc('konten/pilihan').get()).data()?.isi ?? { kategori: [], fasilitas: [], tipe: [], area: [] };

function cekJamBuka(jam) {
  return Object.fromEntries(['seninKamis', 'jumat', 'akhirPekan'].map((k) => {
    const buka = angka(jam?.[k]?.[0], 'Jam buka', 0, 22);
    return [k, [buka, angka(jam[k][1], 'Jam tutup', buka + 1, 24)]];
  }));
}

export function cekProfil(isi, pil) {
  const u = {};
  if (isi.nama !== undefined) u.nama = teks(isi.nama, 'Nama studio', 100);
  if (isi.tentang !== undefined) u.tentang = teks(isi.tentang, 'Tentang studio', 1000);
  if (isi.alamat !== undefined) u.alamat = teks(isi.alamat, 'Alamat', 200);
  if (isi.whatsapp !== undefined) u.whatsapp = teks(isi.whatsapp, 'WhatsApp', 20);
  if (isi.telepon !== undefined) u.telepon = teks(isi.telepon, 'Telepon', 20);
  if (isi.aturanStudio !== undefined) u.aturanStudio = daftarTeks(isi.aturanStudio, 'Aturan studio');
  if (isi.fasilitas !== undefined) u.fasilitas = daftarTeks(isi.fasilitas, 'Fasilitas', pil.fasilitas);
  if (isi.kategori !== undefined) u.kategori = daftarTeks(isi.kategori, 'Kategori', pil.kategori);
  if (isi.jamBuka !== undefined) u.jamBuka = cekJamBuka(isi.jamBuka);
  if (isi.foto !== undefined) u.foto = daftarTeks(isi.foto, 'Foto').map(cekFoto);
  return u;
}

export function cekRoom(isi, pil) {
  const { nama, tipe, kapasitas, ukuran, harga, dibuka } = isi ?? {};
  return {
    nama: teks(nama, 'Nama room', 50), tipe: pilihan(tipe, 'Tipe', pil.tipe), kapasitas: angka(kapasitas, 'Kapasitas', 1, 100),
    ukuran: teks(ukuran, 'Ukuran', 50), harga: angka(harga, 'Harga per jam', 1000, 10_000_000), dibuka: dibuka !== false,
  };
}
