import { FieldValue } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { getDb } from './firebase.js';

const MATI = ['messaging/registration-token-not-registered', 'messaging/installation-id-not-registered'];

// Antrean `push` ditulis `kabari` di transaksi yang sama, jadi yang batal nggak ikut terkirim.
export function pantauPush() {
  getDb().collection('push').onSnapshot((snap) => {
    for (const { type, doc } of snap.docChanges()) {
      if (type === 'added') kirimPush(doc).catch((err) => console.error('Push:', err.message));
    }
  }, (err) => {
    console.error('Pantau push:', err.message);
    setTimeout(pantauPush, 5000);
  });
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
