/// Satu tindakan yang tercatat di Log Aktivitas.
class LogEntry {
  const LogEntry(this.time, this.by, this.text, this.about);

  final DateTime time;
  final String by;
  final String text;

  /// Kode booking atau nama halaman yang terkait.
  final String about;
}

List<LogEntry> sampleLog() => [
  LogEntry(
    DateTime(2026, 12, 27, 12, 3),
    'Tika Rahma',
    'Mengirim ulang e-ticket',
    'SND-2712-079',
  ),
  LogEntry(
    DateTime(2026, 12, 27, 10, 41),
    'Galih Saputro',
    'Mengubah banner “Masih ada slot malam ini”',
    'Banner',
  ),
  LogEntry(
    DateTime(2026, 12, 27, 10, 12),
    'Ayu Lestari',
    'Menambah catatan booking',
    'SND-2712-084',
  ),
  LogEntry(
    DateTime(2026, 12, 26, 17, 22),
    'Galih Saputro',
    'Mematikan banner “Latihan awal tahun”',
    'Banner',
  ),
  LogEntry(
    DateTime(2026, 12, 24, 15, 30),
    'Galih Saputro',
    'Mengirim promo ke 284 pengguna',
    'Notifikasi',
  ),
  LogEntry(
    DateTime(2026, 12, 21, 10, 5),
    'Reza Maulana',
    'Mencairkan Rp24.030.000 ke 5 mitra',
    'Pencairan',
  ),
  LogEntry(
    DateTime(2026, 12, 21, 9, 48),
    'Tika Rahma',
    'Memblokir pengguna Lukman Hakim',
    'Pengguna',
  ),
];
