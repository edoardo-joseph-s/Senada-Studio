// npm run admin -- email@kamu.com "Nama Lengkap"
// Membuat (atau mengangkat) super admin panel Senada. Kata sandinya dibuat sendiri lewat tautan yang dicetak.
import { randomBytes } from 'node:crypto';
import { auth, getDb } from './firebase.js';
import { buatAkun } from './akun.js';

const [, , email, nama] = process.argv;
if (!email || !nama) {
  console.error('Pakai: npm run admin -- email@kamu.com "Nama Lengkap"');
  process.exit(1);
}
const { uid } = await buatAkun(email, nama);
// Kata sandi lama ikut diganti, supaya orang yang lebih dulu mendaftar dengan email ini nggak ikut jadi admin.
await auth().updateUser(uid, { emailVerified: true, password: randomBytes(32).toString('base64url') });
await auth().revokeRefreshTokens(uid);
await getDb().doc(`staf/${uid}`).set({ panel: 'senada', peran: 'admin_utama', email: email.toLowerCase() });
console.log(`Super admin siap: ${email}`);
console.log('Buat kata sandinya lewat tautan ini (rahasia, sekali pakai):');
console.log(await auth().generatePasswordResetLink(email));
