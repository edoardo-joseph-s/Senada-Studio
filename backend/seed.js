// npm run seed mengisi aturan, pilihan, FAQ, dan kebijakan awal. Yang sudah ada nggak ditimpa.
import { getDb } from './firebase.js';
import { ATURAN_AWAL } from './aturan.js';

const db = getDb();
const now = Date.now();
const pilihan = {
  kategori: ['Rehearsal', 'Recording', 'Podcast', 'Mixing'], fasilitas: ['AC', 'Wi-Fi', 'Parkir', 'Operator'], tipe: ['Regular', 'Deluxe', 'VIP'],
  area: ['Jakarta Barat', 'Jakarta Selatan', 'Tangerang', 'Jakarta Pusat', 'Jakarta Timur', 'Jakarta Utara', 'Depok', 'Bekasi'],
};
const bagian = (...isi) => isi.map(([judul, teks]) => ({ judul, teks }));
const konten = {
  aturan: ATURAN_AWAL,
  pilihan: { isi: pilihan, diubah: now },
  syarat: { versi: '0.1', diubah: now, isi: bagian(
    ['Booking dan pembayaran', 'Pembayaran pakai QRIS dan harus selesai dalam 5 menit. Booking aktif setelah pembayaran berhasil.'],
    ['Ubah jadwal dan pembatalan', 'Jadwal bisa diubah atau dibatalkan maksimal H-1 sebelum sesi mulai.'],
    ['Refund', 'Sewa studio dan PPN dikembalikan penuh dalam 3–7 hari kerja ke rekening yang kamu isi waktu membatalkan. Biaya layanan dan biaya aplikasi tidak dikembalikan. Kalau akun dihapus, uang pesanan yang masih aktif hangus.'],
    ['Keterlambatan', 'Batas keterlambatan maksimal 15 menit dari jam mulai.'],
    ['Aturan pemakaian studio', 'Pakai alat sewajarnya dan rapikan lagi setelah sesi. Makanan cuma boleh di luar ruangan. Kerusakan karena kelalaian ditanggung penyewa.']) },
  privasi: { versi: '0.1', diubah: now, isi: bagian(
    ['Data yang disimpan', 'Nama, email, nomor HP, riwayat pesanan, ulasan, dan rekening refund kamu.'],
    ['Pemakaian data', 'Dipakai buat memproses booking, kirim notifikasi jadwal, dan bantu kamu kalau ada kendala.'],
    ['Berbagi data', 'Nama, jadwal, dan nomor HP dibagikan ke studio yang kamu pesan. Data transaksi dibagikan ke penyedia pembayaran QRIS. Data rekening cuma dipakai buat kirim refund.'],
    ['Hapus akun dan data', 'Akun bisa dihapus lewat Profil. Data pribadi dihapus setelah itu, kecuali catatan transaksi yang wajib disimpan.'],
    ['Kontak', 'Tanya soal privasi lewat Profil, lalu Pusat Bantuan.']) },
  faq: { diubah: now, isi: [
    ['Gimana cara booking studio?', 'Pilih studio, tanggal, dan jam, terus bayar pakai QRIS. E-Ticket muncul setelah pembayaran berhasil.'],
    ['Jadwal booking bisa diubah?', 'Bisa, maksimal H-1 sebelum sesi, lewat Detail Pesanan.'],
    ['Kalau dibatalkan, dana balik?', 'Sewa dan PPN kembali dalam 3–7 hari kerja kalau dibatalkan maksimal H-1. Biaya layanan dan aplikasi tidak kembali.'],
    ['Kode QR saya kedaluwarsa', 'Kode QR berlaku 5 menit. Pesan ulang selama slotnya belum diambil orang lain.'],
    ['Boleh datang telat?', 'Maksimal 15 menit dari jam mulai.'],
  ].map(([tanya, jawab]) => ({ tanya, jawab, tampil: true })) },
  banner: { diubah: now, isi: [{ judul: 'Jadwal kamu berubah?', keterangan: 'Ganti jam langsung dari Detail Pesanan sampai H-1', tombol: 'Lihat Pesanan', tujuan: 'pesanan', gambar: null, mulai: null, selesai: null, tampil: true }] },
};

async function buat(path, data) {
  try {
    await db.doc(path).create(data);
    console.log('dibuat  ', path);
  } catch (err) {
    if (err.code !== 6) throw err; // 6: sudah ada
    console.log('dilewati', path);
  }
}

for (const [id, isi] of Object.entries(konten)) await buat(`konten/${id}`, isi);
