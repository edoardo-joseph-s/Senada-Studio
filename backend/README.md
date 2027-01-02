# Backend Senada Studio

Express di Cloudflare Workers, dengan Firestore dan Firebase Auth. Aturannya mengikuti desain di FigCraft: booking 2 jam, bayar QRIS 5 menit, ubah atau batal maksimal H-1, telat maksimal 15 menit.

## Menjalankan

1. `npm install`
2. Simpan kunci Firebase di folder ini sebagai `serviceAccountKey.json` (jangan pernah di-commit), lalu salin `.env.example` jadi `.env` dan hapus baris `SERVICE_ACCOUNT=` yang kosong. Isi dengan PowerShell:

   ```powershell
   "SERVICE_ACCOUNT='$(Get-Content serviceAccountKey.json -Raw | ConvertFrom-Json | ConvertTo-Json -Compress)'" | Add-Content .env
   ```
3. Di Firebase Console, buka Authentication lalu nyalakan Email/Password.
4. `npm run seed` mengisi aturan, pilihan, FAQ, dan kebijakan awal. Yang sudah ada nggak ditimpa.
5. `npm run admin -- email@kamu.com "Nama Lengkap"` membuat super admin dan mencetak tautan buat kata sandinya.
6. `npm run dev` menyalakan server di port 3000. Cron nggak jalan sendiri di laptop, jadi booking kedaluwarsa baru diproses di Cloudflare.

## Memasang di Cloudflare

Paket gratis cukup, tanpa kartu kredit.

1. `npx wrangler login`
2. `npm run deploy`. Alamatnya dicetak di akhir, bentuknya `https://senada-backend.<akun>.workers.dev`.
3. Pasang kuncinya dengan PowerShell:

   ```powershell
   Get-Content serviceAccountKey.json -Raw | npx wrangler secret put SERVICE_ACCOUNT
   ```
4. Kalau pembayaran sudah dipakai, pasang juga `SUMOPOD_API_KEY`, `SUMOPOD_WEBHOOK_SECRET`, dan `SUMOPOD_URL` lewat `npx wrangler secret put <nama>`.
5. Buka `/health`. Hasilnya harus `"firestore":"ok"`.

Perubahan kode dipasang dengan mengulang `npm run deploy`. Kuncinya nggak perlu diisi lagi. Log-nya ada di dashboard Cloudflare atau `npx wrangler tail`.

Panel admin dipasang terpisah lewat `npm run deploy:panel`, alamatnya https://senada-panel.edoardosila07.workers.dev. Ulangi setiap kode panelnya berubah. Kalau alamat backend berubah, ganti juga di `package.json`.

Batas paket gratis: 100 ribu permintaan per hari, 10 ms CPU dan 50 permintaan keluar per permintaan. Karena itu `sapu` memproses 12 booking per menit, dan menyetujui pencairan sebaiknya maksimal 10 studio sekali jalan.

`firebase-admin` nggak bisa jalan di Workers, jadi `firestore.js` dan `firebase.js` memanggil REST API Google langsung dengan bentuk pemanggilan yang sama.

Email ke penyewa dan mitra ditulis ke koleksi `mail`. Supaya benar-benar terkirim, pasang ekstensi **Trigger Email** (butuh paket Blaze).

`firestore.rules` menutup akses langsung dari aplikasi. Pasang dengan `firebase deploy --only firestore:rules --project <id-project>`. Ini mengganti aturan yang sekarang aktif.

`npm test` menguji semua alur di emulator lokal (butuh Firebase CLI dan Java), nggak menyentuh data asli.

## Realtime

`GET /langsung` adalah aliran Server-Sent Events. Setiap backend menulis ke Firestore, isinya `data: <koleksi>` (mis. `bookings`), lalu aplikasi mengambil ulang bagian itu lewat endpoint biasa. Yang dikabari cuma yang berhak melihatnya. Perubahan yang dibuat langsung di Firebase Console nggak ikut dikabarkan.

## Login

Aplikasi masuk lewat Firebase Auth SDK, bukan lewat backend. Setelah itu panggil `POST /api/akun/masuk`, lalu kirim `Authorization: Bearer <idToken>` di setiap permintaan. Setelah verifikasi email, panggil `getIdToken(true)`. Ganti email, hapus akun, ganti rekening studio, dan menyetujui pencairan butuh login ulang maksimal 5 menit sebelumnya.

Kesalahan selalu berbentuk `{ "error": "pesan siap tampil", ... }`. Waktu berupa milidetik, tanggal `YYYY-MM-DD` WIB, `jam` berupa angka 0–23.

## Aplikasi penyewa (`/api`)

| Layar | Endpoint |
|---|---|
| Daftar, Masuk | `POST /akun/masuk {nama?}` |
| Verifikasi Email | `POST /akun/verifikasi {kode}`, `POST /akun/verifikasi/kirim` |
| Lupa Kata Sandi | `POST /akun/lupa-sandi {email}`, `POST /akun/sandi-baru {email, kode, sandi}` |
| Profil, Edit Profil, Pengaturan Notifikasi | `GET /akun`, `PATCH /akun {nama, noHp, foto, notif, setujuVersi}` |
| Ganti Email | `POST /akun/email {email}`, `POST /akun/email/verifikasi {kode}` |
| Hapus Akun | `DELETE /akun {alasan?}` |
| Notifikasi | `GET /akun/notifikasi`, `POST /akun/notifikasi/dibaca` |
| Notifikasi push | `PUT /akun/perangkat` `{id}` setelah masuk. `kabari` menulis antrean `push`, lalu server mengirimnya lewat Firebase Cloud Messaging |
| Bagikan studio | `GET /s/:studioId` (di luar `/api`), halaman yang membuka `senada://buka/studio/:studioId` |
| Favorit, Terakhir Dilihat | `PUT` / `DELETE /akun/favorit/:studioId`, `PUT /akun/dilihat/:studioId`, isinya lewat `GET /studios?id=a,b` |
| Home, Cari, Filter, Peta | `GET /studios?q&kota&area&kategori&fasilitas&hargaMin&hargaMaks&kapasitas&tanggal&lat&lng&urut=terdekat\|rating\|termurah` |
| Detail Studio, Ulasan | `GET /studios/:id`, `GET /studios/:id/ulasan?bintang&foto=1` |
| Pilih Jadwal | `GET /studios/:id/jadwal?tanggal`, `POST /bookings {studioId, roomId, tanggal, jam, catatan?}` |
| Pembayaran | `POST /bookings/:kode/qris` → `{tautan}` halaman bayar (juga buat Coba Lagi) |
| Sudah terlanjur bayar? | `POST /bookings/:kode/cek-bayar` |
| Pesanan Saya, Detail, E-Ticket | `GET /bookings`, `GET /bookings/:kode` (`qrCheckin` = isi QR) |
| Ubah Jadwal | `POST /bookings/:kode/jadwal {tanggal, jam}` |
| Batalkan Pesanan | `POST /bookings/:kode/batal {alasan, rekening: {bank, nomor, nama}}` (belum bayar: kosong) |
| Isi / Perbaiki Rekening | `POST /bookings/:kode/rekening {bank, nomor, nama}` |
| Merasa datang? Laporkan | `POST /bookings/:kode/lapor-datang` |
| Tulis Ulasan, Ulasan Saya | `POST /bookings/:kode/ulasan {bintang, teks?, foto?}`, `GET /ulasan`, `POST /ulasan/:kode/lapor {alasan}` |
| Pusat Bantuan | `GET /bantuan`, `POST /bantuan {topik, pesan, kode?}`, `POST /bantuan/:id/pesan {pesan}` |
| Foto | `POST /foto` (isi gambar mentah, maks 700 KB) → `{url}`, `GET /foto/:id` (foto KTP cuma buat pemiliknya dan tim Senada) |
| Daftar jadi mitra | `GET` / `POST /pendaftaran`, `PUT /pendaftaran/:id {…isian, ajukan?}`, `GET /pendaftaran/aturan` (termasuk komisi) |
| S&K, Privasi, FAQ, Banner, Filter | `GET /konten/syarat\|privasi\|faq\|banner\|pilihan\|aturan` |

Status booking: `belum_bayar`, `aktif`, `sedang_main`, `selesai`, `tidak_datang`, `dibatalkan`, `kedaluwarsa`. "Dicek" = `bayarTelat.status: "dicek"`.
Status refund: `menunggu_rekening`, `ditahan` (nama nggak cocok), `menunggu`, `gagal`, `terkirim`.

## Panel studio (`/api/panel/studio/:studioId`)

`GET /`, `PATCH /`, `GET /notifikasi`, `GET /bookings?tanggal|bulan&status&roomId&q`, `GET /bookings/:kode`, `POST /bookings/:kode/selesai|tidak-datang|batal|batal-tanda`, `POST /checkin {qr, mulai?, paksa?}`, `GET /jadwal?tanggal`, `POST /blokir`, `POST /buka-blokir`, `PUT /rooms/:id` (`baru` buat menambah), `DELETE /rooms/:id`, `PUT /rooms/:id/alat`, `GET /ulasan`, `POST /ulasan/:kode/balas|lapor`, `GET` / `PUT /staf`, `DELETE /staf/:uid`, `GET /pendapatan?bulan=YYYY-MM` (pemilik dan pengelola), `PUT /rekening {bank, nomor, nama}` (pemilik saja)

## Panel tim Senada (`/api/panel/tim`)

`GET /notifikasi`, `GET /bookings`, `GET /bookings/:kode`, `POST /bookings/:kode/jadwal|tiket|batal|catatan|cocokkan|refund`, `GET /pembayaran/dicek`, `GET /refund?status`, `GET` / `POST /pencairan {studio: [{studioId, dibayar}]}`, `GET /pencairan/riwayat`, `POST /pencairan/:id {aksi: gagal|kirim_ulang, alasan?}`, `GET /rekening`, `POST /rekening/:studioId {cocok, nomor, alasan?}`, `GET /studios`, `POST /studios/:id/aktif`, `POST /undang-studio {nama, email}`, `GET /pendaftaran`, `POST /pendaftaran/:id {aksi: cek|setujui|perbaiki|tolak}`, `GET /ulasan?dilaporkan=1`, `POST /ulasan/:kode/tampil`, `GET /pengguna?q=email`, `POST /pengguna/:uid/blokir`, `GET /bantuan?status`, `POST /bantuan/:id`, `GET` / `PUT /konten/:id`, `PUT /pilihan`, `GET` / `PUT /aturan`, `GET` / `PUT /anggota`, `DELETE /anggota/:uid`, `GET /log`

`GET /api/panel/saya` memberi tahu peran dan studio akun yang sedang masuk.

## Pembayaran (SumoPod)

1. Di [dashboard SumoPod](https://sumopod.com/dashboard/managed-payment), salin API Key ke `SUMOPOD_API_KEY` (di `.env` untuk laptop, `wrangler secret put` untuk Cloudflare). Mulai dari mode Sandbox.
2. Buka Settings → Webhook, isi `https://<alamat-server>/api/webhook/sumopod`, lalu **Save & Test**. Alamatnya harus bisa dijangkau dari internet, jadi `localhost` nggak bisa.
3. Salin Signing Secret (`whsec_...`) ke `SUMOPOD_WEBHOOK_SECRET`.
4. Biarkan **Charge fee to customer** mati. Kalau jumlahnya beda dari total booking, pembayarannya masuk ke "perlu dicocokkan".
5. Setelah lolos verifikasi Live, ganti kedua kunci dan `SUMOPOD_URL=https://api-pay.sumopod.com`.

SumoPod nggak punya cek status. Kalau webhook gagal sampai, kirim ulang dari tab Webhooks di dashboard-nya. Tautan bayar berlaku minimal 1 jam, jadi yang dibayar setelah batas booking masuk ke "perlu dicocokkan" di panel.

## Pencairan

- Minggunya Senin sampai Minggu, dan baru bisa disetujui mulai hari Senin berikutnya. Yang dihitung sesi `selesai` dan `tidak_datang`, dikurangi komisi.
- `dibayar` harus sama dengan angka di `GET /pencairan`. Kalau hitungannya sudah berubah, studio itu ditolak dan yang lain tetap jalan. Hasilnya dicek per studio: ada `id` kalau berhasil, `error` kalau nggak.
- Rekening baru menahan pencairan sampai tim menyetujuinya. Sesi yang tertahan ikut pencairan berikutnya.
- Sesi yang di-refund setelah dicairkan dipotong dari pencairan berikutnya.
- `POST /pencairan` cuma mencatat dan langsung berstatus `terkirim`. Uangnya ditransfer manual oleh tim ke rekening yang ada di jawabannya.

## Belum ada

Verifikasi 2 langkah panel, promo terjadwal, unduh CSV, dan push notification ke HP. Uang refund juga ditransfer manual oleh tim, backend cuma mencatat statusnya.
