// Pembayaran QRIS lewat SumoPod Managed Payment: https://docs.sumopod.com/api/managed-payment
import { createHmac, timingSafeEqual } from 'node:crypto';
import { Gagal } from './aturan.js';
import { simpanQris, terimaBayar } from './booking.js';

const { SUMOPOD_API_KEY: kunci, SUMOPOD_WEBHOOK_SECRET: rahasia, SUMOPOD_URL: alamat = 'https://api-pay-sandbox.sumopod.com' } = process.env;
// Tanpa SumoPod, pembayaran cuma bisa disimulasikan kalau dinyalakan dengan sengaja.
export const simulasi = !kunci && process.env.SIMULASI_BAYAR === '1' && process.env.NODE_ENV !== 'production';

export async function buatQris(b) {
  if (b.status !== 'belum_bayar' || b.batasBayar <= Date.now()) throw new Gagal(409, 'Waktu bayar habis, jadi slotnya dilepas lagi.');
  if (b.qris) return b.qris;
  if (simulasi) return (await simpanQris(b.kode, { orderId: b.kode, tautan: `https://example.com/?simulasi=${b.kode}` })).qris;
  // Tanpa rahasia webhook, uangnya masuk tapi bookingnya nggak pernah aktif.
  if (!kunci || !rahasia) throw new Gagal(503, 'Pembayaran belum disetel di server.');
  const orderId = `${b.kode}-${Date.now()}`;
  let hasil;
  try {
    const res = await fetch(`${alamat}/api/v1/payments`, {
      method: 'POST',
      headers: { 'X-Api-Key': kunci, 'Content-Type': 'application/json' },
      // Paling singkat 1 jam. Yang dibayar setelah batas booking masuk ke "perlu dicocokkan".
      body: JSON.stringify({ order_id: orderId, amount: b.rincian.total, currency: 'IDR', expires_in_hours: 1, payment_method_type_code: 'QRIS' }),
      signal: AbortSignal.timeout(10_000),
    });
    hasil = await res.json();
    if (!res.ok) console.error('SumoPod:', res.status, hasil.message, hasil.request_id);
  } catch (err) {
    console.error('SumoPod:', err.message);
  }
  if (!hasil?.payment_link_url) throw new Gagal(502, 'Halaman bayar gagal dimuat. Coba lagi, slot kamu masih disimpan.');
  return (await simpanQris(b.kode, { orderId, tautan: hasil.payment_link_url })).qris;
}

function asli(headers, mentah) {
  const harusnya = createHmac('sha256', Buffer.from(rahasia.replace(/^whsec_/, ''), 'base64'))
    .update(`${headers['svix-id']}.${headers['svix-timestamp']}.`).update(mentah).digest();
  // Bisa lebih dari satu tanda tangan selama rahasianya baru diganti.
  return String(headers['svix-signature']).split(' ').some((t) => {
    const dikirim = Buffer.from(t.replace(/^v1,/, ''), 'base64');
    return dikirim.length === harusnya.length && timingSafeEqual(dikirim, harusnya);
  });
}

// Kiriman lama yang diulang aman, karena payment_id yang sama cuma dicatat sekali.
export async function webhookSumopod(headers, mentah) {
  let isi;
  try {
    isi = JSON.parse(mentah);
  } catch {
    throw new Gagal(400, 'Isinya bukan JSON.');
  }
  // "Save & Test" dikirim sebelum rahasianya ada, dan nggak mengubah apa pun.
  if (isi?.event_type === 'payment.test') return;
  if (!rahasia) throw new Gagal(503, 'SumoPod belum disetel.');
  if (!asli(headers, mentah)) throw new Gagal(403, 'Tanda tangan salah.');
  const { payment_id: id, order_id: orderId, amount, paid_at: pada } = isi.data ?? {};
  const kode = /^(SND-\d{4}-\d+)-\d+$/.exec(orderId)?.[1];
  // Pembayaran yang dibuat manual di dashboard SumoPod bukan booking.
  if (isi.event_type !== 'payment.completed' || !kode) return;
  await terimaBayar(kode, { id, jumlah: amount, pada: Date.parse(pada) || Date.now() });
}

export const simulasiBayar = (b) => terimaBayar(b.kode, { id: `SIM-${b.kode}`, jumlah: b.rincian.total, pada: Date.now() });
