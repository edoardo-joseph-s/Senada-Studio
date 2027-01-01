import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/switch_row.dart';
import 'navigation.dart';

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  /// Di design cuma jawaban pertama yang ada isinya. Sisanya disusun dari
  /// aturan di halaman lain.
  static const questions = {
    'Gimana cara booking studio?':
        'Pilih studio, tanggal, dan jam, terus bayar pakai QRIS. E-Ticket '
        'muncul setelah pembayaran berhasil.',
    'Jadwal booking bisa diubah?':
        'Bisa, maksimal H-1 sebelum sesi. Buka Detail Pesanan, terus pencet '
        'Ubah Jadwal.',
    'Kalau dibatalkan, dana balik?':
        'Sewa studio dan PPN balik dalam 3–7 hari kerja kalau kamu batal '
        'maksimal H-1. Biaya layanan dan aplikasi nggak dikembalikan.',
    'Kode QR saya kedaluwarsa':
        'Kode QR cuma berlaku 5 menit, habis itu slotnya dilepas lagi. Kamu '
        'bisa pesan ulang selama slotnya belum diambil orang lain.',
    'Boleh datang telat?': 'Boleh, maksimal 15 menit dari jam mulai.',
  };

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  int? _open = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppPage(
      title: 'Pusat Bantuan',
      padding: AppPage.listPadding,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Pertanyaan Umum',
              style: AppText.subtitle.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpace.xs),
            for (final (index, MapEntry(key: question, value: answer))
                in HelpPage.questions.entries.indexed) ...[
              if (index > 0) const Divider(),
              _question(context, index, question, answer),
            ],
          ],
        ),
        Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [
              const TitleText(
                'Masih butuh bantuan?',
                'Kirim pertanyaan kamu, tim Senada bakal bantu.',
              ),
              AppButton.outline('Hubungi Kami', onPressed: context.openSupport),
            ],
          ),
        ),
      ],
    );
  }

  Widget _question(
    BuildContext context,
    int index,
    String question,
    String answer,
  ) {
    final colors = context.colors;
    final open = index == _open;
    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        onTap: () => setState(() => _open = open ? null : index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              Row(
                spacing: AppSpace.md,
                children: [
                  Expanded(
                    child: Text(
                      question,
                      style: AppText.label.copyWith(color: colors.textPrimary),
                    ),
                  ),
                  RotatedBox(
                    quarterTurns: open ? 2 : 0,
                    child: AppIcon('chevron_down', color: colors.textPrimary),
                  ),
                ],
              ),
              if (open)
                Text(
                  answer,
                  style: AppText.body.copyWith(color: colors.textSecondary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
