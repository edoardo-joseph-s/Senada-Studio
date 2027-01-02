import '../../models/dates.dart';

/// Isi kotak notifikasi di panel.
class PanelNotice {
  PanelNotice.fromJson(Map<String, dynamic> json)
    : title = json['judul'],
      text = json['isi'],
      code = json['kode'],
      time = wib(json['pada']);

  final String title;
  final String text;
  final String? code;
  final DateTime time;

  /// Halaman yang berhubungan dengan isinya.
  String path({required bool team}) {
    final about = title.toLowerCase();
    if (team) {
      if (about.contains('dicocokkan')) return '/pembayaran/$code';
      if (about.contains('refund')) return '/refund/$code';
      if (about.contains('pengajuan')) return '/studio?tab=pengajuan';
      if (about.contains('rekening')) return '/studio';
      if (about.contains('pesan') || about.contains('bantuan')) {
        return '/bantuan';
      }
    } else {
      if (about.contains('ulasan')) return '/ulasan';
      if (about.contains('pencairan') || about.contains('rekening')) {
        return '/pendapatan';
      }
    }
    return code == null ? '/' : '/booking/$code';
  }
}
