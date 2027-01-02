// Jalur yang dilewati emulator: tanda tangan token login, token akun layanan, dan pengiriman push.
import assert from 'node:assert/strict';
import { generateKeyPairSync } from 'node:crypto';
import { test } from 'node:test';
import { SignJWT, decodeJwt, exportJWK } from 'jose';

delete process.env.FIRESTORE_EMULATOR_HOST;
delete process.env.FIREBASE_AUTH_EMULATOR_HOST;
const google = generateKeyPairSync('rsa', { modulusLength: 2048 });
const layanan = generateKeyPairSync('rsa', { modulusLength: 2048 });
process.env.SERVICE_ACCOUNT = JSON.stringify({
  project_id: 'uji', client_email: 'server@uji.example', private_key: layanan.privateKey.export({ type: 'pkcs8', format: 'pem' }),
});

const dikirim = [];
globalThis.fetch = async (url, opsi) => {
  url = String(url);
  if (url.includes('/jwk/')) return Response.json({ keys: [{ ...(await exportJWK(google.publicKey)), kid: 'k1', alg: 'RS256', use: 'sig' }] });
  dikirim.push([url, opsi]);
  if (url.includes('oauth2')) return Response.json({ access_token: 'akses', expires_in: 3600 });
  return JSON.parse(opsi.body).message.fid === 'mati'
    ? Response.json({ error: { status: 'NOT_FOUND', details: [{ '@type': 'type.googleapis.com/google.firebase.fcm.v1.FcmError', errorCode: 'UNREGISTERED' }] } }, { status: 404 })
    : Response.json({ name: 'ok' });
};
const { auth, getMessaging } = await import('../firebase.js');

const kini = Math.floor(Date.now() / 1000);
const BENAR = { iss: 'https://securetoken.google.com/uji', aud: 'uji', sub: 'u1', iat: kini - 10, exp: kini + 600, auth_time: kini - 10, email_verified: true };
const buat = (isi, kunci = google.privateKey, kepala = { alg: 'RS256', kid: 'k1' }) => new SignJWT({ ...BENAR, ...isi }).setProtectedHeader(kepala).sign(kunci);

test('token login cuma diterima kalau asli dan masih berlaku', async () => {
  const isi = await auth().verifyIdToken(await buat());
  assert.deepEqual([isi.uid, isi.email_verified], ['u1', true]);
  const b64 = (o) => Buffer.from(JSON.stringify(o)).toString('base64url');
  const palsu = {
    'kunci orang lain': await buat({}, layanan.privateKey),
    'tanpa tanda tangan': `${b64({ alg: 'none' })}.${b64(BENAR)}.`,
    HS256: await buat({}, Buffer.alloc(32, 1), { alg: 'HS256', kid: 'k1' }),
    'project lain': await buat({ aud: 'lain' }),
    'penerbit lain': await buat({ iss: 'https://securetoken.google.com/lain' }),
    kedaluwarsa: await buat({ exp: kini - 60 }),
    'uid kosong': await buat({ sub: '' }),
    'tanpa auth_time': await buat({ auth_time: undefined }),
    'dari masa depan': await buat({ iat: kini + 600 }),
  };
  for (const [nama, token] of Object.entries(palsu)) await assert.rejects(auth().verifyIdToken(token), undefined, nama);
});

test('push dikirim pakai token akun layanan, ponsel mati dikenali', async () => {
  const { responses } = await getMessaging().sendEachForMulticast({ fids: ['hidup'], notification: { title: 'Halo', body: 'Isi' } });
  assert.equal(responses[0].success, true);
  const [[, minta], [url, kirim]] = dikirim;
  const klaim = decodeJwt(minta.body.get('assertion'));
  assert.deepEqual([klaim.iss, klaim.aud], ['server@uji.example', 'https://oauth2.googleapis.com/token']);
  assert.equal(url, 'https://fcm.googleapis.com/v1/projects/uji/messages:send');
  assert.equal(kirim.headers.Authorization, 'Bearer akses');
  assert.deepEqual(JSON.parse(kirim.body), { message: { notification: { title: 'Halo', body: 'Isi' }, fid: 'hidup' } });
  const mati = await getMessaging().sendEachForMulticast({ fids: ['mati'], notification: {} });
  assert.equal(mati.responses[0].error.code, 'messaging/installation-id-not-registered');
  assert.equal(dikirim.filter(([u]) => u.includes('oauth2')).length, 1); // tokennya dipakai lagi
});
