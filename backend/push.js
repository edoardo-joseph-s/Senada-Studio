import { getMessaging } from './firebase.js';
import { FieldValue, getDb } from './firestore.js';

const MATI = ['messaging/registration-token-not-registered', 'messaging/installation-id-not-registered'];

const SEKALI = 8; // paket gratis Workers membatasi 50 permintaan keluar sekali jalan

// Antrean `push` ditulis `kabari` di transaksi yang sama, jadi yang batal nggak ikut terkirim.
// Hasilnya true kalau mungkin masih ada sisa.
export async function kirimAntrean() {
  const { docs } = await getDb().collection('push').limit(SEKALI).get();
  await Promise.all(docs.map((d) => kirimPush(d).catch((err) => console.error('Push:', err.message))));
  return docs.length === SEKALI;
}

export async function kirimPush(doc, pengirim = getMessaging()) {
  const { uid, judul, isi } = doc.data();
  try {
    await doc.ref.delete({ exists: true }); // dihapus dulu, supaya nggak pernah terkirim dua kali
  } catch (err) {
    if (err.code === 5) return; // 5: sudah diambil server lain
    throw err;
  }
  const ref = getDb().doc(`users/${uid}`);
  const perangkat = (await ref.get()).data()?.perangkat ?? [];
  if (perangkat.length === 0) return;
  const { responses } = await pengirim.sendEachForMulticast({ fids: perangkat, notification: { title: judul, body: isi } });
  const mati = perangkat.filter((_, i) => MATI.includes(responses[i].error?.code));
  if (mati.length) await ref.update({ perangkat: FieldValue.arrayRemove(...mati) });
}
