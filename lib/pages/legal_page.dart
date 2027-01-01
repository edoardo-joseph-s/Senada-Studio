import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/app_page.dart';

/// Halaman teks bernomor. Isinya masih draf dari design.
class LegalPage extends StatelessWidget {
  const LegalPage.terms({super.key})
    : title = 'Syarat & Ketentuan',
      sections = termsText;

  const LegalPage.privacy({super.key})
    : title = 'Kebijakan Privasi',
      sections = privacyText;

  final String title;
  final Map<String, String> sections;

  static const termsText = {
    'Booking dan pembayaran':
        'Pembayaran pakai QRIS dan harus selesai dalam 5 menit. Booking aktif '
        'setelah pembayaran berhasil.',
    'Ubah jadwal dan pembatalan':
        'Jadwal bisa diubah atau dibatalkan maksimal H-1 sebelum sesi mulai.',
    'Refund':
        'Sewa studio dan PPN dikembalikan penuh dalam 3–7 hari kerja ke '
        'rekening yang kamu isi waktu membatalkan. Biaya layanan dan biaya '
        'aplikasi tidak dikembalikan. Kalau akun dihapus, uang pesanan yang '
        'masih aktif hangus.',
    'Keterlambatan': 'Batas keterlambatan maksimal 15 menit dari jam mulai.',
    'Aturan pemakaian studio':
        'Pakai alat sewajarnya dan rapikan lagi setelah sesi. Makanan cuma '
        'boleh di luar ruangan. Kerusakan karena kelalaian ditanggung penyewa.',
  };

  static const privacyText = {
    'Data yang disimpan':
        'Nama, email, nomor HP, riwayat pesanan, ulasan, dan rekening refund '
        'kamu.',
    'Pemakaian data':
        'Dipakai buat memproses booking, kirim notifikasi jadwal, dan bantu '
        'kamu kalau ada kendala.',
    'Berbagi data':
        'Nama, jadwal, dan nomor HP dibagikan ke studio yang kamu pesan. Data '
        'transaksi dibagikan ke penyedia pembayaran QRIS. Data rekening cuma '
        'dipakai buat kirim refund.',
    'Hapus akun dan data':
        'Akun bisa dihapus lewat Profil. Data pribadi dihapus setelah itu, '
        'kecuali catatan transaksi yang wajib disimpan.',
    'Kontak': 'Tanya soal privasi lewat Profil, lalu Pusat Bantuan.',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppPage(
      title: title,
      padding: AppPage.listPadding,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.md,
          ),
          decoration: BoxDecoration(
            color: colors.accentSubtle,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Text(
            'Draf. Ganti dengan teks resmi dari Senada Studio.',
            style: AppText.caption.copyWith(color: colors.textSecondary),
          ),
        ),
        for (final (index, MapEntry(key: heading, value: text))
            in sections.entries.indexed)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.xs,
            children: [
              Semantics(
                header: true,
                child: Text(
                  '${index + 1}. $heading',
                  style: AppText.subtitle.copyWith(color: colors.textPrimary),
                ),
              ),
              Text(
                text,
                style: AppText.body.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
      ],
    );
  }
}
