import 'dates.dart';

class Review {
  Review.fromJson(Map<String, dynamic> json)
    : code = json['kode'],
      author = json['nama'],
      studioName = json['studioNama'],
      studioPhoto = json['studioFoto'],
      session = DateTime.parse(json['tanggal']),
      at = wib(json['dibuat']),
      stars = json['bintang'],
      room = '${json['tipe']} Room · ${json['roomNama']}',
      text = json['teks'],
      photos = [...json['foto']],
      reply = json['balasan']?['teks'],
      hiddenReason = json['disembunyikan'];

  /// Kode booking yang diulas.
  final String code;
  final String author;
  final String studioName;
  final String? studioPhoto;
  final DateTime session;
  final DateTime at;
  final int stars;
  final String room;
  final String text;
  final List<String> photos;
  final String? reply;

  /// Terisi kalau ulasannya disembunyikan tim Senada.
  final String? hiddenReason;
}
