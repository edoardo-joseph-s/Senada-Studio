// Kunci akun layanan Firebase dan token untuk memanggil API Google.
import { SignJWT, importPKCS8 } from 'jose';

const kunci = () => (process.env.SERVICE_ACCOUNT ? JSON.parse(process.env.SERVICE_ACCOUNT) : null);
const emulator = () => Boolean(process.env.FIRESTORE_EMULATOR_HOST);
export const siap = () => emulator() || Boolean(process.env.SERVICE_ACCOUNT);

let idProyek;
export function proyek() {
  if (emulator()) return 'demo-senada';
  idProyek ??= kunci()?.project_id;
  if (!idProyek) throw new Error('SERVICE_ACCOUNT belum diisi.');
  return idProyek;
}

// Yang disimpan hasilnya, bukan promise-nya: di Workers, permintaan lain nggak boleh menunggu I/O milik permintaan ini.
let token = { nilai: null, sampai: 0 };
let sumber = mintaToken;
// Di Workers tokennya diambil dari Durable Object, karena membuat tanda tangan di tiap isolate memakan jatah CPU.
export const ambilTokenDari = (fn) => { sumber = fn; };

async function tokenAkses() {
  if (token.sampai <= Date.now()) token = await sumber();
  return token.nilai;
}

export async function mintaToken() {
  const { client_email: email, private_key: pem } = kunci();
  const aud = 'https://oauth2.googleapis.com/token';
  const assertion = await new SignJWT({ scope: 'https://www.googleapis.com/auth/cloud-platform https://www.googleapis.com/auth/firebase.messaging' })
    .setProtectedHeader({ alg: 'RS256', typ: 'JWT' }).setIssuer(email).setAudience(aud).setIssuedAt().setExpirationTime('1h').sign(await importPKCS8(pem, 'RS256'));
  const res = await fetch(aud, { method: 'POST', body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion }) });
  const isi = await res.json();
  if (!res.ok) throw new Error(`Token Google: ${isi.error_description ?? isi.error}`);
  return { nilai: isi.access_token, sampai: Date.now() + (isi.expires_in - 300) * 1000 };
}

export async function google(url, body, lokal = false) {
  const res = await fetch(url, {
    method: 'POST', headers: { Authorization: `Bearer ${lokal ? 'owner' : await tokenAkses()}`, 'Content-Type': 'application/json' }, body: JSON.stringify(body),
  });
  return { ok: res.ok, isi: await res.json().catch(() => null) };
}
