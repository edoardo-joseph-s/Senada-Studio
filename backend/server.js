// Pintu masuk Cloudflare Workers. Dijalankan lewat `npm run dev` dan dipasang lewat `npm run deploy`.
import { httpServerHandler } from 'cloudflare:node';
import express from 'express';
import { firestoreReady, getDb } from './firebase.js';
import { Gagal } from './aturan.js';
import { akun } from './akun.js';
import { webhookSumopod } from './bayar.js';
import { bagikan } from './bagikan.js';
import { sapu } from './booking.js';
import { foto } from './foto.js';
import { langsung } from './langsung.js';
import { panel } from './panel.js';
import { pendaftaran } from './pendaftaran.js';
import { penyewa } from './penyewa.js';

export { Siaran } from './langsung.js';

const CORS = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'Authorization, Content-Type', 'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE' };
const app = express();
// Sebelum express.json, karena tanda tangannya dihitung dari isi mentah.
app.post('/api/webhook/sumopod', express.raw({ type: () => true, limit: '200kb' }), async (req, res) => {
  await webhookSumopod(req.headers, req.body);
  res.json({ ok: true });
});
app.use(express.json({ limit: '200kb' }));
// Aman dibuka untuk semua asal: aksesnya lewat header Authorization, bukan cookie.
app.use((req, res, next) => {
  res.set(CORS);
  if (req.method === 'OPTIONS') return res.sendStatus(204);
  next();
});

app.get('/health', async (_req, res) => {
  if (!firestoreReady()) {
    return res.json({ server: 'ok', firestore: 'not configured' });
  }
  try {
    await getDb().doc('_health/ping').get();
    res.json({ server: 'ok', firestore: 'ok' });
  } catch (err) {
    res.status(503).json({ server: 'ok', firestore: 'error', error: err.message });
  }
});

app.get('/s/:id', bagikan);
app.use('/api/foto', foto);
app.use('/api/akun', akun);
app.use('/api/pendaftaran', pendaftaran);
app.use('/api/panel', panel);
app.use('/api', penyewa);

app.use((_req, _res, next) => next(new Gagal(404, 'Alamat ini nggak ada.')));
app.use((err, _req, res, _next) => {
  const status = err instanceof Gagal || err.expose ? err.status : 500; // expose: kesalahan body dari Express
  if (status === 500) console.error(err);
  res.status(status).json({ error: status === 500 ? 'Server lagi bermasalah. Coba lagi sebentar.' : err.message, ...err.data });
});

const PORT = 8080; // cuma penanda di dalam Workers, bukan port sungguhan
app.listen(PORT);
const lewatExpress = httpServerHandler({ port: PORT });

export default {
  async fetch(request, env, ctx) {
    // Di luar Express, karena alirannya diteruskan utuh dari Durable Object.
    if (request.method !== 'GET' || new URL(request.url).pathname !== '/api/langsung') return lewatExpress.fetch(request, env, ctx);
    try {
      const { body, headers } = await langsung(request);
      return new Response(body, { headers: { ...Object.fromEntries(headers), ...CORS } });
    } catch (err) {
      if (!(err instanceof Gagal)) console.error(err);
      return Response.json({ error: err instanceof Gagal ? err.message : 'Server lagi bermasalah. Coba lagi sebentar.' }, { status: err.status ?? 500, headers: CORS });
    }
  },
  scheduled: () => sapu(),
};
