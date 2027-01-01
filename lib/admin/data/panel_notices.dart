/// Isi panel notifikasi: judul, keterangan, dan halaman tujuannya.
typedef PanelNotice = ({String title, String text, String path, bool unread});

const teamNotices = <PanelNotice>[
  (
    title: '1 pembayaran perlu dicocokkan',
    text: 'SND-2712-088 · Rp295.600',
    path: '/pembayaran/SND-2712-088',
    unread: true,
  ),
  (
    title: 'Refund baru masuk',
    text: 'SND-3012-112 · Raka Pratama',
    path: '/refund',
    unread: true,
  ),
  (
    title: 'Pengajuan studio: Studio Kala',
    text: 'Kemang · 26 Des 2026',
    path: '/studio?tab=pengajuan',
    unread: false,
  ),
  (
    title: 'Pesan lewat 12 jam',
    text: 'Yoga Saputra',
    path: '/bantuan',
    unread: false,
  ),
  (
    title: 'Rekening mitra perlu diperiksa',
    text: 'Melodi Hub',
    path: '/studio/melodi-hub',
    unread: false,
  ),
  (
    title: 'Biaya layanan berubah',
    text: 'Lihat Aturan & Biaya',
    path: '/aturan',
    unread: false,
  ),
];

const studioNotices = <PanelNotice>[
  (
    title: 'Penyewa bilang dia datang',
    text: 'Yusuf Hidayat · SND-2612-038',
    path: '/booking/SND-2612-038',
    unread: true,
  ),
  (
    title: 'Booking baru',
    text: 'Fajar Ramadhan · SND-3112-130',
    path: '/booking/SND-3112-130',
    unread: true,
  ),
  (
    title: 'Booking dibatalkan penyewa',
    text: 'Intan Permata · SND-2612-030',
    path: '/booking/SND-2612-030',
    unread: true,
  ),
  (
    title: 'Ulasan baru, bintang 3',
    text: 'Salsa Amalia · Deluxe Room',
    path: '/ulasan',
    unread: false,
  ),
  (
    title: '1 alat perlu diservis',
    text: 'Ampli Marshall DSL40, Room 2',
    path: '/alat',
    unread: false,
  ),
  (
    title: 'Rekening ditolak tim Senada',
    text: 'Nama pemilik nggak cocok',
    path: '/pendapatan',
    unread: false,
  ),
  (
    title: 'Pencairan gagal dikirim',
    text: 'Sesi 14–20 Des 2026',
    path: '/pendapatan',
    unread: false,
  ),
];
