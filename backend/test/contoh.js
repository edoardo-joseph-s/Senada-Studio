// Studio contoh, cuma dipakai tes di emulator.
import { getDb } from '../firebase.js';

const room = (n, tipe, harga, kapasitas = 4) => ({ id: `room-${n}`, nama: `Room ${n}`, tipe, kapasitas, ukuran: '5 × 4 m', harga, dibuka: true, alat: [] });
const alat = (nama, merek, jumlah, kategori, kondisi = 'baik') => ({ nama, merek, jumlah, kategori, kondisi });
const alatAkustika = [
  alat('Drum Set', 'Yamaha Stage Custom + Zildjian', 1, 'Instrumen'), alat('Gitar Listrik', 'Fender Stratocaster Standard', 2, 'Instrumen'),
  alat('Bass Listrik', 'Ibanez 4-String', 1, 'Instrumen'), alat('Keyboard', 'Roland Juno-DS 61 Keys', 1, 'Instrumen'),
  alat('Speaker Aktif', 'Yamaha DBR12 (12 inch)', 2, 'Audio & Amplifier'), alat('Ampli Gitar & Bass', 'Marshall DSL40 & Ampeg BA-115', 3, 'Audio & Amplifier'),
  alat('Audio Mixer', 'Soundcraft Ui16 (16 channel)', 1, 'Audio & Amplifier'), alat('Mic Vokal', 'Shure SM58 + Stand Mic', 3, 'Vokal & Aksesoris'),
  alat('Headphone Monitor', 'Audio-Technica ATH-M40x', 4, 'Vokal & Aksesoris'),
];
// Titik peta cuma perkiraan per area.
const studios = {
  akustika: ['Akustika Space', 'Akustika Music Group', 'Kemanggisan', 'Jakarta Barat', 'Jl. Kemanggisan Raya No. 45, Palmerah, Jakarta Barat', -6.2009, 106.7852,
    [room(1, 'Deluxe', 150000, 6), room(2, 'Deluxe', 150000, 6), room(3, 'VIP', 225000, 6)].map((r) => ({ ...r, alat: alatAkustika }))],
  gema: ['Gema Studio', 'Kelola sendiri', 'Kemanggisan', 'Jakarta Barat', 'Kemanggisan, Jakarta Barat', -6.1975, 106.7831, [room(1, 'Regular', 120000, 6), room(2, 'Regular', 120000, 6)]],
  irama: ['Irama Space', 'Kelola sendiri', 'Kemanggisan', 'Jakarta Barat', 'Jl. Anggrek Cakra No. 7, Palmerah, Jakarta Barat', -6.1998, 106.7809, [room(1, 'Regular', 130000), room(2, 'Regular', 130000)]],
  'ruang-nada': ['Ruang Nada Studio', 'Kelola sendiri', 'Tanjung Duren', 'Jakarta Barat', 'Tanjung Duren, Jakarta Barat', -6.1772, 106.7855, [room(1, 'Regular', 110000, 6), room(2, 'Regular', 110000, 6)]],
  melodi: ['Melodi Hub', 'Kelola sendiri', 'Tanjung Duren', 'Jakarta Barat', 'Tanjung Duren, Jakarta Barat', -6.1749, 106.7886, [room(1, 'Regular', 100000), room(2, 'Regular', 100000)]],
  bintaro: ['Senada Studio Bintaro', 'Senada Studio', 'Bintaro', 'Tangerang', 'Jl. Bintaro Utama No. 8, Bintaro, Tangerang Selatan', -6.2726, 106.7415, [room(1, 'Deluxe', 150000), room(2, 'Regular', 100000)]],
  kemang: ['Senada Studio Kemang', 'Senada Studio', 'Kemang', 'Jakarta Selatan', 'Jl. Kemang Raya No. 12, Kemang, Jakarta Selatan', -6.2607, 106.8136, [room(1, 'Regular', 100000), room(2, 'Regular', 120000), room(3, 'VIP', 225000, 8)]],
  'nada-kita': ['Nada Kita', 'Kelola sendiri', 'Palmerah', 'Jakarta Barat', 'Palmerah, Jakarta Barat', -6.2071, 106.7972, [room(1, 'Regular', 115000), room(2, 'Regular', 115000)], 'Renovasi gedung sampai 15 Jan 2027'],
};

export async function isiStudioContoh() {
  for (const [id, [nama, pengelola, area, kota, alamat, lat, lng, rooms, alasanNonaktif = null]] of Object.entries(studios)) {
    await getDb().doc(`studios/${id}`).set({
      nama, pengelola, area, kota, alamat, lat, lng, rooms, alasanNonaktif, aktif: !alasanNonaktif, foto: [], rating: {}, whatsapp: '', telepon: '',
      tentang: 'Ruangan ber-AC, tinggal colok dan main.', kategori: ['Rehearsal'], fasilitas: ['AC', 'Wi-Fi', 'Parkir'], dibuat: Date.now(),
      aturanStudio: ['Jangan merokok di dalam ruangan'],
      jamBuka: { seninKamis: [10, 22], jumat: [10, 22], akhirPekan: [10, 22] },
    });
  }
}
