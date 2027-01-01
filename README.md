# Senada Studio

Aplikasi booking studio musik, dibuat dengan Flutter. Repo ini berisi dua aplikasi:

- **Aplikasi mobile** untuk penyewa: cari studio, pilih jadwal, bayar QRIS, e-ticket, ubah jadwal, refund, dan ulasan.
- **Panel admin** di website untuk tim Senada, pemilik dan staf studio, serta calon mitra.

## Status

Tampilan dan alur kedua aplikasi sudah jadi, tapi datanya masih contoh di memori dan hilang saat aplikasi dimuat ulang.

| Bagian | Status |
|---|---|
| Tampilan aplikasi mobile | Jadi, kecuali login dan daftar akun |
| Tampilan panel admin | Jadi |
| Firebase | Project sudah disiapkan, tapi data aplikasi dan panel belum terhubung ke Firestore |
| Login, pembayaran QRIS, unggah foto, kamera QR, email | Masih simulasi |
| Backend | Ada di branch `feat/backend-booking`, belum digabung ke `main` |

## Menjalankan

Butuh Flutter dengan Dart 3.14 ke atas. Project ini dites dengan Flutter 3.50.3.

```sh
flutter pub get
```

Aplikasi mobile, di HP atau emulator Android:

```sh
flutter run
```

Panel admin, di browser:

```sh
flutter run -d chrome -t lib/main_admin.dart
```

Akun contoh, kata sandi sementara, dan kode 6 digit untuk panel ada di [`lib/admin/data/panel_accounts.dart`](lib/admin/data/panel_accounts.dart). Menu yang tampil mengikuti peran akunnya.

## Build

```sh
flutter build apk
flutter build web -t lib/main_admin.dart
```

Jangan pasang panel di internet dengan data asli dulu. Akun dan kata sandi sementaranya ikut terkirim ke browser.

## Isi project

| Folder | Isi |
|---|---|
| `lib/main.dart` | Awal aplikasi mobile |
| `lib/main_admin.dart` | Awal panel admin |
| `lib/pages` | Halaman aplikasi mobile |
| `lib/state` | Data dan aksi aplikasi mobile |
| `lib/models`, `lib/data` | Model dan data contoh |
| `lib/theme`, `lib/widgets` | Warna, teks, jarak, dan komponen yang dipakai bersama |
| `lib/admin/pages` | Halaman panel tim Senada dan login |
| `lib/admin/studio` | Halaman panel studio dan pendaftaran mitra |
| `lib/admin/data` | Data contoh panel |
| `test` | Tes aplikasi mobile dan panel (berawalan `admin_`) |

## Sebelum membuat PR

```sh
dart format lib test
flutter analyze
flutter test
```

Buat branch dari `main` terbaru dan arahkan PR ke `main`.

## Firebase dan keamanan

- Project Firebase: `senada-studio-database`.
- Simpan kunci `serviceAccountKey.json` di folder `backend` laptop masing-masing. Berkas ini sudah diabaikan Git dan jangan pernah di-commit.
- `firestore.rules` yang sekarang membuka koleksi `users` untuk siapa saja dan cuma cocok untuk percobaan. Tutup dulu sebelum menyimpan data asli.

Kalau build Android gagal atau Firestore menolak akses, lihat [`CATATAN-PERBAIKAN.md`](CATATAN-PERBAIKAN.md).
