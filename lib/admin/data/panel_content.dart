import '../../models/dates.dart';

/// `null` tetap kosong.
int? _toServer(DateTime? date) => date == null
    ? null
    : DateTime.utc(
        date.year,
        date.month,
        date.day,
        date.hour,
      ).subtract(const Duration(hours: 7)).millisecondsSinceEpoch;

class PanelBanner {
  PanelBanner();

  PanelBanner.fromJson(Map<String, dynamic> json)
    : title = json['judul'],
      text = json['keterangan'],
      button = json['tombol'],
      target = json['tujuan'],
      photo = json['gambar'],
      start = json['mulai'] == null ? null : wib(json['mulai']),
      end = json['selesai'] == null ? null : wib(json['selesai']),
      on = json['tampil'];

  String title = '';
  String text = '';
  String button = '';

  /// `pencarian`, `pesanan`, atau `studio/<id>`.
  String? target;
  String? photo;

  /// `null` berarti tampil tanpa batas waktu.
  DateTime? start;
  DateTime? end;
  bool on = true;

  Map<String, Object?> get json => {
    'judul': title.trim(),
    'keterangan': text.trim(),
    'tombol': button.trim(),
    'tujuan': target,
    'gambar': photo,
    'mulai': _toServer(start),
    'selesai': _toServer(end),
    'tampil': on,
  };

  String get schedule => switch ((start, end)) {
    (null, null) => 'Tanpa batas',
    (null, final to?) => 'Sampai ${to.dateLabel}',
    (final from?, null) => 'Mulai ${from.dateLabel}',
    (final from?, final to?) when from.dateOnly == to.dateOnly =>
      '${from.dayMonth}, ${from.timeLabel}–${to.timeLabel}',
    (final from?, final to?) => dateRangeLabel(from, to),
  };
}

/// Pertanyaan umum di Pusat Bantuan.
class Faq {
  const Faq(this.question, this.answer, {this.on = true});

  Faq.fromJson(Map<String, dynamic> json)
    : question = json['tanya'],
      answer = json['jawab'],
      on = json['tampil'];

  final String question;
  final String answer;
  final bool on;

  Map<String, Object> get json => {
    'tanya': question,
    'jawab': answer,
    'tampil': on,
  };
}

/// Syarat & Ketentuan atau Kebijakan Privasi.
class Policy {
  Policy.fromJson(this.slug, this.title, Map<String, dynamic> json)
    : sections = {
        for (final part in json['isi']) part['judul'] as String: part['teks'],
      },
      version = json['versi'],
      updated = wib(json['diubah']);

  final String slug;
  final String title;

  /// Judul bagian dan isinya.
  final Map<String, String> sections;
  final String version;
  final DateTime updated;

  /// `0.1` jadi `1.0`, `1.0` jadi `2.0`.
  String get nextVersion =>
      '${(int.tryParse(version.split('.').first) ?? 0) + 1}.0';
}

/// Isian yang bisa dipilih studio, seperti yang tersimpan di server.
enum OptionKind {
  areas('area'),
  categories('kategori'),
  roomTypes('tipe'),
  facilities('fasilitas');

  const OptionKind(this.key);

  final String key;
}
