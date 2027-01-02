// Firebase Auth dan Cloud Messaging lewat REST, bentuknya meniru firebase-admin. Firestore ada di firestore.js.
import { createRemoteJWKSet, decodeJwt, jwtVerify } from 'jose';
import { google, proyek, siap } from './google.js';

export { getDb } from './firestore.js';
export const firestoreReady = siap;

const KODE = { USER_NOT_FOUND: 'auth/user-not-found', EMAIL_NOT_FOUND: 'auth/user-not-found', EMAIL_EXISTS: 'auth/email-already-exists' };
const gagal = (pesan = 'Firebase Auth gagal dihubungi') => Object.assign(new Error(pesan), { code: KODE[pesan.split(' ')[0]] ?? 'auth/internal-error' });

async function akun(aksi, body) {
  const host = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  const akar = host ? `http://${host}/identitytoolkit.googleapis.com` : 'https://identitytoolkit.googleapis.com';
  const { ok, isi } = await google(`${akar}/v1/projects/${proyek()}/accounts${aksi}`, body, Boolean(host));
  if (!ok) throw gagal(isi?.error?.message);
  return isi;
}

async function cari(syarat) {
  const u = (await akun(':lookup', syarat)).users?.[0];
  if (!u) throw gagal('USER_NOT_FOUND');
  return { uid: u.localId, email: u.email, emailVerified: Boolean(u.emailVerified), displayName: u.displayName };
}

const kunciGoogle = createRemoteJWKSet(new URL('https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com'));

// Syaratnya mengikuti https://firebase.google.com/docs/auth/admin/verify-id-tokens
async function verifyIdToken(token) {
  const id = proyek();
  const syarat = { audience: id, issuer: `https://securetoken.google.com/${id}` };
  let isi;
  if (process.env.FIREBASE_AUTH_EMULATOR_HOST) {
    isi = decodeJwt(token); // token emulator nggak ditandatangani
    if (isi.aud !== syarat.audience || isi.iss !== syarat.issuer || !(isi.exp > Date.now() / 1000)) throw gagal('Token nggak berlaku');
  } else {
    ({ payload: isi } = await jwtVerify(token, kunciGoogle, { ...syarat, algorithms: ['RS256'], requiredClaims: ['exp', 'iat', 'sub', 'auth_time'] }));
    const kini = Date.now() / 1000 + 5;
    if (isi.iat > kini || isi.auth_time > kini) throw gagal('Token nggak berlaku');
  }
  if (typeof isi.sub !== 'string' || !isi.sub || isi.sub.length > 128) throw gagal('Token nggak berlaku');
  return { ...isi, uid: isi.sub };
}

const layanan = {
  verifyIdToken,
  getUser: (uid) => cari({ localId: [uid] }),
  getUserByEmail: (email) => cari({ email: [email] }),
  createUser: async ({ email }) => layanan.getUser((await akun('', { email })).localId),
  updateUser: (uid, ubah) => akun(':update', { localId: uid, ...ubah }),
  revokeRefreshTokens: (uid) => akun(':update', { localId: uid, validSince: String(Math.floor(Date.now() / 1000)) }),
  deleteUser: (uid) => akun(':delete', { localId: uid }),
  generatePasswordResetLink: async (email) => (await akun(':sendOobCode', { requestType: 'PASSWORD_RESET', email, returnOobLink: true })).oobLink,
};
export const auth = () => layanan;

const pengirim = {
  async sendEachForMulticast({ fids, ...pesan }) {
    const responses = await Promise.all(fids.map(async (fid) => {
      try {
        const { ok, isi } = await google(`https://fcm.googleapis.com/v1/projects/${proyek()}/messages:send`, { message: { ...pesan, fid } });
        if (ok) return { success: true };
        const { details = [], status, message } = isi?.error ?? {};
        const kode = details.find((d) => d.errorCode)?.errorCode ?? status;
        if (!['UNREGISTERED', 'NOT_FOUND'].includes(kode)) console.error('FCM:', kode, message);
        return { success: false, error: { code: ['UNREGISTERED', 'NOT_FOUND'].includes(kode) ? 'messaging/installation-id-not-registered' : `messaging/${kode}` } };
      } catch (err) {
        console.error('FCM:', err.message);
        return { success: false, error: { code: 'messaging/internal-error' } };
      }
    }));
    return { responses };
  },
};
export const getMessaging = () => pengirim;
