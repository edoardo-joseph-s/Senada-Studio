import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_page.dart';
import '../widgets/menu_row.dart';
import '../widgets/order_parts.dart';
import '../widgets/overlays.dart';
import '../widgets/switch_row.dart';

const _pagePadding = EdgeInsets.fromLTRB(
  AppSpace.screen,
  AppSpace.lg,
  AppSpace.screen,
  AppSpace.xl,
);

class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  static const _groups = {
    'Booking': [
      ('Pengingat jadwal', 'Dikirim sebelum sesi kamu mulai'),
      ('Status pembayaran', 'Batas bayar dan pembayaran berhasil'),
      (
        'Perubahan dan refund',
        'Jadwal diubah, pesanan batal, dan dana kembali',
      ),
    ],
    'Lainnya': [
      ('Pengingat ulasan', 'Ajakan kasih ulasan setelah sesi selesai'),
      ('Promo', 'Diskon dan penawaran studio'),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return AppPage(
      title: 'Pengaturan Notifikasi',
      padding: _pagePadding,
      children: [
        for (final MapEntry(key: title, value: settings) in _groups.entries)
          SettingsGroup(title, [
            for (final (name, text) in settings)
              SwitchRow(
                title: name,
                text: text,
                value: !app.mutedNotifications.contains(name),
                onChanged: (_) => app.toggleNotification(name),
              ),
          ]),
      ],
    );
  }
}

/// Yang mengubah cara masuk belum dibuat, ikut halaman autentikasi.
class SecurityPage extends StatelessWidget {
  const SecurityPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Keamanan Akun',
      padding: _pagePadding,
      children: [
        SettingsGroup('Info Masuk', [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
            child: Row(
              spacing: AppSpace.md,
              children: [
                Expanded(child: TitleText('Email', context.app.email)),
                StatusPill('Terverifikasi', color: context.colors.success),
              ],
            ),
          ),
          SwitchRow(
            title: 'Masuk dengan Google',
            text: 'Masuk tanpa ketik kata sandi',
            value: false,
            onChanged: (_) => context.comingSoon('Masuk dengan Google'),
          ),
        ]),
        SettingsGroup('Kata Sandi', [
          MenuRow(
            icon: 'lock',
            label: 'Ubah Kata Sandi',
            onTap: () => context.comingSoon('Ubah Kata Sandi'),
          ),
        ]),
      ],
    );
  }
}
