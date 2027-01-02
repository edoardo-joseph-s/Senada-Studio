/// Format tanggal Indonesia, supaya tidak perlu paket lokalisasi.
const weekdaysShort = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
const _weekdays = [
  'Minggu',
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
];
const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

extension DateLabels on DateTime {
  DateTime get dateOnly => DateTime(year, month, day);

  DateTime addDays(int days) => DateTime(year, month, day + days, hour, minute);

  String get _month => _months[month - 1].substring(0, 3);

  /// `27 Des`
  String get dayMonth => '$day $_month';

  /// `27 Des 2026`
  String get dateLabel => '$dayMonth $year';

  /// `Min, 27 Des`
  String get weekdayDayMonth => '${weekdaysShort[weekday % 7]}, $dayMonth';

  /// `Min, 27 Des 2026`
  String get shortLabel => '$weekdayDayMonth $year';

  /// `Minggu, 27 Des 2026`
  String get longLabel => '${_weekdays[weekday % 7]}, $dateLabel';

  /// `Des 2026`
  String get monthLabel => '$_month $year';

  /// `Desember 2026`
  String get monthLongLabel => '${_months[month - 1]} $year';

  /// `09:41`
  String get timeLabel => '${_two(hour)}:${_two(minute)}';
}

/// `21–27 Des 2026` atau `30 Nov–6 Des 2026`
String dateRangeLabel(DateTime from, DateTime to) =>
    '${from.month == to.month && from.year == to.year ? from.day : from.dayMonth}'
    '–${to.dateLabel}';

String _two(int value) => '$value'.padLeft(2, '0');

/// `04:59`
String countdownLabel(Duration left) =>
    '${_two(left.inMinutes)}:${_two(left.inSeconds % 60)}';

/// Waktu dari server dalam jam WIB, di zona waktu mana pun ponselnya berada.
DateTime wib(int milliseconds) {
  final at = DateTime.fromMillisecondsSinceEpoch(
    milliseconds + const Duration(hours: 7).inMilliseconds,
    isUtc: true,
  );
  return DateTime(at.year, at.month, at.day, at.hour, at.minute, at.second);
}

DateTime wibNow() => wib(DateTime.now().millisecondsSinceEpoch);

/// `2026-12-27`, bentuk tanggal di server.
String dateKey(DateTime date) =>
    '${date.year}-${_two(date.month)}-${_two(date.day)}';

/// `2 hari lalu`
String agoLabel(DateTime at, DateTime now) {
  final days = now.dateOnly.difference(at.dateOnly).inDays;
  return switch (days) {
    <= 0 => 'Hari ini',
    1 => 'Kemarin',
    < 7 => '$days hari lalu',
    < 30 => '${days ~/ 7} minggu lalu',
    _ => at.dateLabel,
  };
}
