// Klien Firestore lewat REST. Bentuk pemanggilannya meniru firebase-admin, yang nggak bisa jalan di Cloudflare Workers.
// Isinya cuma yang dipakai backend ini: tipe data Date, GeoPoint, dan referensi dokumen nggak didukung.
import { randomBytes } from 'node:crypto';
import { google, proyek } from './google.js';

// Nomornya sama dengan firebase-admin, karena dipakai pemanggil (5: nggak ada, 6: sudah ada).
const KODE = { NOT_FOUND: 5, ALREADY_EXISTS: 6, ABORTED: 10 };
const OPERATOR = { '==': 'EQUAL', '<=': 'LESS_THAN_OR_EQUAL', in: 'IN', 'array-contains': 'ARRAY_CONTAINS' };
const MAKS_COBA = 5;

async function panggil(aksi, body, induk = '') {
  const host = process.env.FIRESTORE_EMULATOR_HOST;
  const akar = `${host ? `http://${host}` : 'https://firestore.googleapis.com'}/v1/${awalan()}`;
  const { ok, isi } = await google(`${akar}${induk && `/${induk}`}:${aksi}`, body, Boolean(host));
  if (ok) return isi;
  const { message = 'Firestore gagal dihubungi', status } = (Array.isArray(isi) ? isi[0] : isi)?.error ?? {};
  throw Object.assign(new Error(`Firestore ${aksi}: ${message}`), { code: KODE[status] ?? status });
}
const awalan = () => `projects/${proyek()}/databases/(default)/documents`;
const idBaru = () => randomBytes(15).toString('base64url').replace(/[-_]/g, 'x');

// ---- Nilai ----

class Ubahan {
  constructor(jenis, nilai) {
    this.jenis = jenis;
    this.nilai = nilai;
  }
}
export const FieldValue = {
  delete: () => new Ubahan('hapus'),
  increment: (n) => new Ubahan('increment', n),
  arrayUnion: (...v) => new Ubahan('appendMissingElements', v),
  arrayRemove: (...v) => new Ubahan('removeAllFromArray', v),
};

const peta = (v) => v !== null && typeof v === 'object' && !Array.isArray(v) && !Buffer.isBuffer(v) && !(v instanceof Ubahan);

export function keNilai(v) {
  if (v === null) return { nullValue: null };
  if (typeof v === 'string') return { stringValue: v };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (Number.isSafeInteger(v)) return { integerValue: String(v) };
  if (Number.isFinite(v)) return { doubleValue: v };
  if (Buffer.isBuffer(v)) return { bytesValue: v.toString('base64') };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(keNilai) } };
  if (peta(v) && [Object.prototype, null].includes(Object.getPrototypeOf(v))) return { mapValue: { fields: keFields(v) } };
  throw new TypeError(`Nilai ini nggak bisa disimpan di Firestore: ${v instanceof Ubahan ? `FieldValue ${v.jenis}` : String(v)}`);
}
const keFields = (o) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, keNilai(v)]));

export function dariNilai(n) {
  const [jenis, v] = Object.entries(n)[0];
  if (jenis === 'nullValue') return null;
  if (jenis === 'integerValue' || jenis === 'doubleValue') return Number(v);
  if (jenis === 'bytesValue') return Buffer.from(v, 'base64');
  if (jenis === 'arrayValue') return (v.values ?? []).map(dariNilai);
  if (jenis === 'mapValue') return dariFields(v.fields);
  return v;
}
const dariFields = (f = {}) => Object.fromEntries(Object.entries(f).map(([k, v]) => [k, dariNilai(v)]));

const jalur = (bagian) => bagian.map((b) => (/^[A-Za-z_]\w*$/.test(b) ? b : `\`${b.replace(/[\\`]/g, '\\$&')}\``)).join('.');

// Memisahkan data biasa, daftar field yang disentuh, dan FieldValue.
function urai(pasangan) {
  const data = {};
  const mask = [];
  const transforms = [];
  for (const [bagian, v] of pasangan) {
    const fieldPath = jalur(bagian);
    if (v instanceof Ubahan && v.jenis !== 'hapus') {
      transforms.push({ fieldPath, [v.jenis]: v.jenis === 'increment' ? keNilai(v.nilai) : { values: v.nilai.map(keNilai) } });
      continue;
    }
    mask.push(fieldPath);
    if (v instanceof Ubahan) continue;
    let o = data;
    for (const b of bagian.slice(0, -1)) o = o[b] ??= {};
    o[bagian.at(-1)] = v;
  }
  return { data, mask, transforms };
}
// Untuk merge: yang disentuh cuma daun terdalam, jadi isi map yang lain tetap utuh.
const daun = (o, awal = []) => Object.entries(o).flatMap(([k, v]) => (peta(v) && Object.keys(v).length ? daun(v, [...awal, k]) : [[[...awal, k], v]]));

// ---- Tulisan ----

const TULIS = {
  set(ref, isi, { merge = false } = {}) {
    const { data, mask, transforms } = urai(merge ? daun(isi) : Object.entries(isi).map(([k, v]) => [[k], v]));
    return { ref, data, kirim: { update: { name: ref.nama, fields: keFields(data) }, ...(merge && { updateMask: { fieldPaths: mask } }), updateTransforms: transforms } };
  },
  create(ref, isi) {
    const t = TULIS.set(ref, isi);
    t.kirim.currentDocument = { exists: false };
    return t;
  },
  update(ref, isi) {
    const { data, mask, transforms } = urai(Object.entries(isi).map(([k, v]) => [k.split('.'), v]));
    return { ref, data, sebagian: true, kirim: { update: { name: ref.nama, fields: keFields(data) }, updateMask: { fieldPaths: mask }, updateTransforms: transforms, currentDocument: { exists: true } } };
  },
  delete(ref, syarat) {
    return { ref, kirim: { delete: ref.nama, ...(syarat && { currentDocument: syarat }) } };
  },
};

let pendengar = null;
// Firestore nggak bisa dipantau dari Workers, jadi yang mengabarkan perubahan adalah penulisnya sendiri.
export const setelahTulis = (fn) => { pendengar = fn; };

async function simpan(tulisan, { transaction, terbaca } = {}) {
  await panggil('commit', { writes: tulisan.map((t) => t.kirim), ...(transaction && { transaction }) });
  pendengar?.(tulisan.map(({ ref, data, sebagian }) => {
    const lama = terbaca?.get(ref.path);
    return { path: ref.path, data: data ? { ...lama, ...data } : lama, lengkap: !sebagian || Boolean(lama) };
  }));
}

// ---- Bacaan ----

class Snap {
  constructor(ref, fields) {
    this.ref = ref;
    this.id = ref.id;
    this.exists = Boolean(fields);
    this.isi = fields;
  }

  data() {
    return this.isi && dariFields(this.isi);
  }
}

async function ambil(refs, baca = panggil) {
  const hasil = await baca('batchGet', { documents: [...new Set(refs.map((r) => r.nama))] });
  const ada = new Map(hasil.filter((h) => h.found).map((h) => [h.found.name, h.found.fields ?? {}]));
  return refs.map((r) => new Snap(r, ada.get(r.nama)));
}

class Ref {
  constructor(path) {
    this.path = path;
    this.id = path.split('/').at(-1);
  }

  get nama() {
    return `${awalan()}/${this.path}`;
  }

  get = async () => (await ambil([this]))[0];
  set = (isi, opsi) => simpan([TULIS.set(this, isi, opsi)]);
  create = (isi) => simpan([TULIS.create(this, isi)]);
  update = (isi) => simpan([TULIS.update(this, isi)]);
  delete = (syarat) => simpan([TULIS.delete(this, syarat)]);
}

class Query {
  constructor(path, syarat = {}) {
    this.path = path;
    this.syarat = syarat;
  }

  tambah = (s) => new Query(this.path, { ...this.syarat, ...s });
  where = (field, op, v) => this.tambah({ where: [...(this.syarat.where ?? []), { fieldFilter: { field: { fieldPath: field }, op: OPERATOR[op], value: keNilai(v) } }] });
  orderBy = (field, arah = 'asc') => this.tambah({ orderBy: [{ field: { fieldPath: field }, direction: arah === 'desc' ? 'DESCENDING' : 'ASCENDING' }] });
  limit = (n) => this.tambah({ limit: n });

  get induk() {
    return this.path.split('/').slice(0, -1).join('/');
  }

  get terstruktur() {
    const { where, ...sisa } = this.syarat;
    return { from: [{ collectionId: this.path.split('/').at(-1) }], ...(where && { where: { compositeFilter: { op: 'AND', filters: where } } }), ...sisa };
  }

  async get(baca = panggil) {
    const hasil = await baca('runQuery', { structuredQuery: this.terstruktur }, this.induk);
    const docs = hasil.filter((h) => h.document).map(({ document: d }) => new Snap(new Ref(d.name.slice(awalan().length + 1)), d.fields ?? {}));
    return { docs, empty: docs.length === 0, size: docs.length };
  }

  count() {
    return { get: async () => {
      const [{ result }] = await panggil('runAggregationQuery', { structuredAggregationQuery: { structuredQuery: this.terstruktur, aggregations: [{ alias: 'n', count: {} }] } }, this.induk);
      return { data: () => ({ count: Number(result.aggregateFields.n.integerValue) }) };
    } };
  }
}

class Koleksi extends Query {
  doc = (id = idBaru()) => new Ref(`${this.path}/${id}`);

  add = async (isi) => {
    const ref = this.doc();
    await ref.create(isi);
    return ref;
  };
}

class Batch {
  tulisan = [];
  terbaca = new Map();

  tambah(jenis, args) {
    this.tulisan.push(TULIS[jenis](...args));
    return this;
  }

  set = (...a) => this.tambah('set', a);
  create = (...a) => this.tambah('create', a);
  update = (...a) => this.tambah('update', a);
  delete = (...a) => this.tambah('delete', a);
  commit = async () => { if (this.tulisan.length) await simpan(this.tulisan, { terbaca: this.terbaca }); };
}

class Transaksi extends Batch {
  constructor(ulang) {
    super();
    this.ulang = ulang; // transaksi yang barusan kalah rebutan, supaya percobaan ini didahulukan
  }

  // Transaksinya dibuka sekalian di bacaan pertama, jadi hemat satu permintaan.
  baca = async (aksi, body, induk) => {
    if (this.tulisan.length) throw new Error('Semua bacaan transaksi harus sebelum tulisan.');
    if (this.dibuka) {
      await this.dibuka;
      return panggil(aksi, { ...body, transaction: this.id }, induk);
    }
    const hasil = panggil(aksi, { ...body, newTransaction: { readWrite: this.ulang ? { retryTransaction: this.ulang } : {} } }, induk);
    this.dibuka = hasil.then((h) => { this.id = h.find((x) => x.transaction).transaction; });
    await this.dibuka;
    return hasil;
  };

  catat = (snaps) => {
    for (const s of snaps) if (s.exists) this.terbaca.set(s.ref.path, s.data());
    return snaps;
  };

  async get(apa) {
    if (apa instanceof Ref) return (await this.getAll(apa))[0];
    const snap = await apa.get(this.baca);
    this.catat(snap.docs);
    return snap;
  }

  getAll = async (...refs) => this.catat(await ambil(refs, this.baca));
  simpan = async () => { if (this.tulisan.length || this.id) await simpan(this.tulisan, { transaction: this.id, terbaca: this.terbaca }); };
  // Melepas kuncinya sekarang juga, supaya orang lain nggak menunggu sampai kedaluwarsa sendiri.
  batal = async () => { if (this.id) await panggil('rollback', { transaction: this.id }).catch(() => {}); };
}

async function runTransaction(fn) {
  let ulang;
  for (let ke = 1; ; ke++) {
    const t = new Transaksi(ulang);
    try {
      const hasil = await fn(t);
      await t.simpan();
      return hasil;
    } catch (err) {
      await t.batal();
      if (err.code !== KODE.ABORTED || ke === MAKS_COBA) throw err;
      ulang = t.id ?? ulang;
      await new Promise((r) => setTimeout(r, Math.random() * 100 * 2 ** ke));
    }
  }
}

const db = { doc: (path) => new Ref(path), collection: (path) => new Koleksi(path), batch: () => new Batch(), getAll: (...refs) => ambil(refs), runTransaction };
export const getDb = () => db;
