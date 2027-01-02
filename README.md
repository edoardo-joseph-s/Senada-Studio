# Senada Studio

Aplikasi booking studio musik, dibuat dengan Flutter. Repo ini berisi dua aplikasi:

- **Aplikasi mobile** untuk penyewa: cari studio, pilih jadwal, bayar QRIS, e-ticket, ubah jadwal, refund, dan ulasan.
- **Panel admin** di website untuk tim Senada, pemilik dan staf studio, serta calon mitra.

## Cara kerjanya

Aplikasi dan panel memakai data yang sama lewat backend di folder [`backend`](backend/README.md) (Express, Firestore, Firebase Auth). Begitu ada yang berubah, backend mengabari semua yang sedang terbuka, jadi booking dari aplikasi langsung muncul di panel dan sebaliknya. Aplikasi nggak pernah membuka Firestore langsung.

Yang masih manual atau belum ada:

- Pembayaran QRIS lewat [SumoPod](https://docs.sumopod.com/guides/managed-payment/create-managed-payment) butuh kunci di `backend/.env` dan backend yang bisa dijangkau dari internet.
- Uang refund dan pencairan ditransfer sendiri oleh tim, panel cuma mencatat statusnya.
- Email booking butuh ekstensi Trigger Email di Firebase. Email verifikasi dan kata sandi sudah dikirim Firebase Auth.
- Scan QR check-in pakai kamera butuh panel yang dibuka lewat HTTPS atau `localhost`. Kodenya juga bisa diketik.
- Notifikasi push dan login Google di iOS butuh akun Apple Developer, dan belum dites.

## Menjalankan

Butuh Flutter dengan Dart 3.14 ke atas dan Node.js. Nyalakan backend dulu, langkahnya ada di [`backend/README.md`](backend/README.md). Lalu:

```sh
flutter pub get
```

Aplikasi mobile. Ganti alamatnya dengan IP laptop yang menjalankan backend (`http://10.0.2.2:3000` untuk emulator Android):

```sh
flutter run --dart-define=API=http://192.168.1.5:3000
```

Panel admin, di browser. Tanpa `API`, alamatnya `http://localhost:3000`:

```sh
flutter run -d chrome -t lib/main_admin.dart
```

Super admin pertama dibuat lewat `npm run admin` di folder `backend`. Anggota tim, studio, dan staf lain diundang dari panel, lalu membuat kata sandinya lewat tautan di email.

## Build

```sh
flutter build apk --dart-define=API=https://alamat-backend
flutter build web -t lib/main_admin.dart --dart-define=API=https://alamat-backend
```

## Isi project

| Folder | Isi |
|---|---|
| `lib/main.dart` | Awal aplikasi mobile |
| `lib/main_admin.dart` | Awal panel admin |
| `lib/pages` | Halaman aplikasi mobile |
| `lib/state` | Data dan aksi aplikasi mobile |
| `lib/data` | Login, panggilan ke backend, dan update langsung |
| `lib/models` | Model |
| `lib/theme`, `lib/widgets` | Warna, teks, jarak, dan komponen yang dipakai bersama |
| `lib/admin/pages` | Halaman panel tim Senada dan login |
| `lib/admin/studio` | Halaman panel studio dan pendaftaran mitra |
| `lib/admin/data` | Model panel |
| `backend` | Server, aturan Firestore, dan tesnya |
| `test` | Tes aplikasi mobile dan panel (berawalan `admin_`) |

## Sebelum membuat PR

```sh
dart format lib test
flutter analyze
flutter test
(cd backend && npm test)
```

Buat branch dari `main` terbaru dan arahkan PR ke `main`.

## Firebase dan keamanan

- Project Firebase: `senada-studio-database`.
- Simpan kunci service account di folder `backend` laptop masing-masing. Berkas ini sudah diabaikan Git dan jangan pernah di-commit.
- `backend/firestore.rules` menutup akses langsung ke Firestore. Pasang dulu sebelum menyimpan data asli.
