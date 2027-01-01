# Catatan Perbaikan Senada Studio

## Status: SUDAH JADI ✅

Ada 3 masalah yang diperbaiki dalam sesi ini, dan ketiganya sudah diverifikasi langsung di HP (Z2458):

1. `flutter run` gagal build — error cache Kotlin (`compileDebugKotlin`).
2. App berhasil keinstall tapi langsung crash — `MainActivity` tidak ditemukan.
3. App terbuka tapi muncul `PERMISSION_DENIED` dari Firestore.

Intinya: build sukses ≠ app jalan. Setiap lapis harus dites sendiri —
build APK, lalu launch activity-nya, lalu cek tampilan/UI-nya di HP.

---

## 1. Build gagal: "Could not close incremental caches"

### Gejalanya

```
Execution failed for task ':firebase_core:compileDebugKotlin'
> Could not close incremental caches in ...\build\firebase_core\kotlin\...
    class-fq-name-to-source.tab, source-to-classes.tab, internal-name-to-source.tab
```

### Penyebabnya

Beda drive antara project dan Pub Cache:

- Project ada di `E:\Workspace\Mobile-Aplications\Senada-Studio\`
- Source plugin (mis. `firebase_core`) ada di Pub Cache default:
  `C:\Users\<user>\AppData\Local\Pub\Cache\...`

Kotlin incremental compilation menyimpan path *relatif* dari folder project
ke file source plugin. Relatif antar-drive (`C:` ke `E:`) itu tidak bisa,
sehingga muncul error tersembunyi di log `--stacktrace`:

```
IllegalArgumentException: this and base files have different roots:
  C:\Users\...\firebase_core-5.3.0\...\FlutterFirebaseCorePlugin.kt
  and E:\Workspace\Mobile-Aplications\Senada-Studio\android
```

Cara cek sendiri penyebab aslinya (pesan di atas hanya gejala):

```powershell
cd android
.\gradlew.bat :firebase_core:compileDebugKotlin --stacktrace
# cari kata "different roots" di output-nya
```

### Cara mengatasi sendiri — dibuat 2 lapis

**Lapis 1 (di dalam project, ikut terbawa ke laptop lain):**

Tambahkan di `android/gradle.properties`:

```properties
kotlin.incremental=false
```

Ini mematikan incremental compilation Kotlin, jadi masalah beda drive
tidak relevan lagi. Aman dipakai di `C:`, `E:`, atau drive mana pun,
di laptop mana pun. Kekurangannya hanya build sedikit lebih lambat.

**Lapis 2 (di laptop ini saja, menyamakan drive):**

Arahkan Pub Cache ke drive yang sama dengan project (project di `E:`),
lewat env `PUB_CACHE` level user Windows:

```powershell
New-Item -ItemType Directory -Force E:\PubCache
[Environment]::SetEnvironmentVariable('PUB_CACHE', 'E:\PubCache', 'User')
$env:PUB_CACHE = 'E:\PubCache'   # untuk sesi terminal yang sedang terbuka
```

Setelah itu tutup-buka terminal/IDE agar env baru terbaca.
Pub Cache lama di `C:` **tidak dihapus** — tetap ada sebagai cadangan.

### Setelah mengubahnya, bersihkan dan build ulang

```powershell
.\android\gradlew.bat --stop
flutter clean
flutter pub get
flutter build apk --debug
```

Hasil verifikasi: build sukses, termasuk saat disimulasikan kondisi
"laptop lain" (project di `E:` + Pub Cache default di `C:`) — tetap lolos
karena Lapis 1. Jadi di laptop lain cukup clone/pull project ini lalu
`flutter pub get` + `flutter run`, tidak perlu menyetel apa-apa lagi.

---

## 2. App crash: `ClassNotFoundException: MainActivity`

### Gejalanya

```
java.lang.ClassNotFoundException:
  Didn't find class "com.senadastudio.app.MainActivity"
Process: com.senadastudio
```

### Penyebabnya

Package `MainActivity.kt` tidak cocok dengan yang diminta manifest:

- `namespace` di `android/app/build.gradle.kts` = `com.senadastudio.app`
  dan `applicationId` = `com.senadastudio`
- Manifest menulis activity relatif: `android:name=".MainActivity"`,
  yang artinya class `com.senadastudio.app.MainActivity`
- Tapi file aslinya masih bawaan template Flutter di folder
  `com/example/senada_studio/` dengan isi `package com.example.senada_studio`

Jadi class yang dicari (`com.senadastudio.app.MainActivity`) memang
tidak ada di APK. Saat `namespace`/`applicationId` diganti (biasanya
saat menghubungkan Firebase), folder `MainActivity.kt` ikut harus dipindah.

### Cara mengatasi sendiri

1. Cek tiga hal ini harus konsisten:
   - `namespace` dan `applicationId` di `android/app/build.gradle.kts`
   - `android:name=".MainActivity"` di `AndroidManifest.xml`
   - Folder + baris `package ...` di `MainActivity.kt`
2. Pindahkan file-nya mengikuti `namespace`, lalu sesuaikan package-nya.
   Yang dilakukan di sini:
   - Hapus: `android/app/src/main/kotlin/com/example/senada_studio/MainActivity.kt`
   - Baru: `android/app/src/main/kotlin/com/senadastudio/app/MainActivity.kt`

   ```kotlin
   package com.senadastudio.app

   import io.flutter.embedding.android.FlutterActivity

   class MainActivity : FlutterActivity()
   ```

   Aturannya: folder file = package. Folder
   `kotlin/com/senadastudio/app/` ↔ `package com.senadastudio.app`.
3. Build, install, lalu **launch** untuk memastikan tidak crash:

```powershell
flutter build apk --debug
flutter install --debug -d <id-device>
adb shell am start -W -n com.senadastudio/com.senadastudio.app.MainActivity
adb shell pidof com.senadastudio   # harus mengeluarkan angka PID, kosong = crash
```

---

## 3. Error Firestore: `PERMISSION_DENIED`

### Gejalanya

Di layar HP muncul:

```
Error: [cloud_firestore/permission-denied] PERMISSION_DENIED:
Missing or insufficient permissions.
```

### Penyebabnya

Ini aturan di **server** Firebase, bukan error di kode Dart. Halaman tes
di `lib/main.dart` membaca/menulis koleksi `users` tanpa login sama sekali
(tidak ada Firebase Auth, tidak ada user yang sign-in), sedangkan
Firestore Rules bawaan menolak akses tanpa autentikasi.
Di project ini sebelumnya juga belum ada `firestore.rules` sama sekali.

### Cara mengatasi sendiri

1. Buat file `firestore.rules` di root project:

   ```
   rules_version = '2';

   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{docId} {
         allow read, write: if true;
       }

       match /{document=**} {
         allow read, write: if false;
       }
     }
   }
   ```

   Artinya: hanya koleksi `users` yang boleh diakses, sisanya ditolak.

2. Daftarkan file itu di `firebase.json`:

   ```json
   {
     "firestore": { "rules": "firestore.rules" }
   }
   ```

   (di project ini digabung dengan konfigurasi FlutterFire yang sudah ada,
   dan dibuat `.firebaserc` berisi project default
   `senada-studio-database` supaya tidak perlu menulis `--project` terus-menerus)

3. Pastikan sudah login, lalu deploy rules-nya dari root project:

   ```powershell
   firebase login:list
   firebase deploy --only firestore:rules
   ```

   Perintah yang sama dipakai setiap kali `firestore.rules` diubah.

4. Verifikasi di HP: error harus hilang (tampil "Belum ada data…"),
   lalu tekan tombol `+` — data tes harus tertulis dan muncul di list.
   Di sesi ini verifikasi itu berhasil (terbuat 1 dokumen tes bernama `Tes`).

### ⚠️ Peringatan keamanan

Rule `if true` di atas **hanya untuk tahap tes** karena app sekarang
belum ada login — siapa pun yang punya API key project bisa membaca
koleksi `users`. Sebelum ada data user sungguhan, ganti menjadi
minimal user yang sudah login:

```
allow read, write: if request.auth != null;
```

dan tambahkan login (Firebase Auth) di app sebelum akses Firestore.

---

## File yang dibuat / diubah dalam perbaikan ini

| File | Perubahan |
|---|---|
| `android/gradle.properties` | Tambah `kotlin.incremental=false` (+ komentar alasannya) |
| Env Windows `PUB_CACHE` | Di-set ke `E:\PubCache` (level user, khusus laptop ini) |
| `android/app/src/main/kotlin/com/senadastudio/app/MainActivity.kt` | Baru — hasil pindahan dari folder `com/example/...` |
| `android/app/src/main/kotlin/com/example/senada_studio/MainActivity.kt` | Dihapus |
| `firestore.rules` | Baru — aturan akses koleksi `users` |
| `firebase.json` | Ditambah bagian `firestore.rules`, isi FlutterFire tetap |
| `.firebaserc` | Baru — project default `senada-studio-database` |

Catatan: folder `backend/` berisi `serviceAccountKey.json` (kunci admin
Firebase). Jangan di-commit ke git dan jangan dibagikan ke siapa pun.

## Checklist kalau error yang sama muncul lagi

1. Build gagal (`compileDebugKotlin`, "different roots")
   → cek `kotlin.incremental=false` masih ada, lalu
   `gradlew --stop`, `flutter clean`, `flutter pub get`.
2. Crash `ClassNotFoundException ... MainActivity`
   → cek folder + baris `package` di `MainActivity.kt` sama dengan
   `namespace` di `build.gradle.kts`.
3. `PERMISSION_DENIED` dari Firestore
   → cek `firestore.rules`, deploy ulang dengan
   `firebase deploy --only firestore:rules`.
