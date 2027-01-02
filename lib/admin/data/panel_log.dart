import '../../models/dates.dart';

/// Satu tindakan yang tercatat di Log Aktivitas.
class LogEntry {
  LogEntry.fromJson(Map<String, dynamic> json)
    : time = wib(json['pada']),
      by = json['nama'],
      text = json['aktivitas'],
      about = json['terkait'] ?? '';

  final DateTime time;
  final String by;
  final String text;

  /// Kode booking atau id yang terkait, boleh kosong.
  final String about;
}
