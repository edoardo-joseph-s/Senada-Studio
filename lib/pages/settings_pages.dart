import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_page.dart';
import '../widgets/menu_row.dart';
import '../widgets/order_parts.dart';
import '../widgets/overlays.dart';
import '../widgets/switch_row.dart';

class NotificationSettingsPage extends StatelessWidget {
  const NotificationSettingsPage({super.key});

  static const _groups = {
    'Booking': [
      ('pengingat', 'Pengingat jadwal', 'Dikirim sebelum sesi kamu mulai'),
      (
        'pembayaran',
        'Status pembayaran',
        'Batas bayar dan pembayaran berhasil',
      ),
      (
        'perubahan',
        'Perubahan dan refund',
        'Jadwal diubah, pesanan batal, dan dana kembali',
      ),
    ],
    'Lainnya': [
      (
        'ulasan',
        'Pengingat ulasan',
        'Ajakan kasih ulasan setelah sesi selesai',
      ),
      ('promo', 'Promo', 'Diskon dan penawaran studio'),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return AppPage(
      title: 'Pengaturan Notifikasi',
      padding: AppPage.listPadding,
      children: [
        for (final MapEntry(key: title, value: settings) in _groups.entries)
          SettingsGroup(title, [
            for (final (kind, name, text) in settings)
              SwitchRow(
                title: name,
                text: text,
                value: app.notifies(kind),
                onChanged: (value) => context.attempt(
                  () => app.updateProfile({
                    'notif': {kind: value},
                  }),
                ),
              ),
          ]),
      ],
    );
  }
}

class SecurityPage extends StatelessWidget {
  const SecurityPage({super.key});

  Future<void> _changePassword(BuildContext context) async {
    final app = context.app;
    final confirmed = await showAppDialog(
      context,
      title: 'Ubah kata sandi?',
      message: 'Kami kirim tautannya ke ${app.email}.',
      cancel: 'Batal',
      confirm: 'Kirim Tautan',
    );
    if (!confirmed || !context.mounted) return;
    if (await context.attempt(() => app.login.sendPasswordReset(app.email)) &&
        context.mounted) {
      context.toast('Tautan terkirim, cek email kamu');
    }
  }

  Future<void> _setGoogle(BuildContext context, bool on) async {
    final app = context.app;
    if (!on && !app.login.hasPassword) {
      context.toast(
        'Bikin kata sandi dulu lewat Ubah Kata Sandi',
        icon: 'info',
      );
      return;
    }
    if (await context.attempt(() => app.login.setGoogle(on))) app.touch({});
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Keamanan Akun',
      padding: AppPage.listPadding,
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
            value: context.app.login.hasGoogle,
            onChanged: (on) => _setGoogle(context, on),
          ),
        ]),
        SettingsGroup('Kata Sandi', [
          MenuRow(
            icon: 'lock',
            label: 'Ubah Kata Sandi',
            onTap: () => _changePassword(context),
          ),
        ]),
      ],
    );
  }
}
