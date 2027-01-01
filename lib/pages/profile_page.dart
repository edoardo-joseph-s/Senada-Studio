import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_page.dart';
import '../widgets/menu_row.dart';
import '../widgets/overlays.dart';
import '../widgets/review_card.dart';
import '../widgets/switch_row.dart';
import 'edit_profile_page.dart';
import 'help_page.dart';
import 'legal_page.dart';
import 'navigation.dart';
import 'settings_pages.dart';
import 'viewed_page.dart';

/// Isi tab Profil.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showAppDialog(
      context,
      title: 'Keluar dari akun?',
      message: 'Kamu harus masuk lagi buat lihat pesanan dan favorit kamu.',
      cancel: 'Batal',
      confirm: 'Ya, Keluar',
    );
    if (confirmed && context.mounted) context.app.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    MenuRow row(String icon, String label, VoidCallback onTap) =>
        MenuRow(icon: icon, label: label, onTap: onTap);
    return AppPage(
      title: 'Profil',
      showBack: false,
      headerLine: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.screen,
        vertical: AppSpace.xl,
      ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.lg,
          children: [
            _account(context, app),
            if (!app.signedIn) AppButton('Masuk', onPressed: app.signIn),
          ],
        ),
        if (app.signedIn) ...[
          SettingsGroup('Aktivitas', bold: true, [
            row(
              'clock',
              'Riwayat Pesanan',
              () => context.openOrders(history: true),
            ),
            row('star_outline', 'Ulasan Saya', context.openMyReviews),
            row(
              'eye',
              'Terakhir Dilihat',
              () => context.push(const ViewedPage()),
            ),
          ]),
          SettingsGroup('Pengaturan', bold: true, [
            row(
              'bell',
              'Notifikasi',
              () => context.push(const NotificationSettingsPage()),
            ),
            row(
              'lock',
              'Keamanan Akun',
              () => context.push(const SecurityPage()),
            ),
          ]),
        ],
        SettingsGroup('Lainnya', bold: true, [
          row('help', 'Pusat Bantuan', () => context.push(const HelpPage())),
          row('document', 'Syarat & Ketentuan', context.openTerms),
          row(
            'privacy',
            'Kebijakan Privasi',
            () => context.push(const LegalPage.privacy()),
          ),
          // Alur hapus akun butuh verifikasi, jadi ikut halaman autentikasi.
          if (app.signedIn)
            row('trash', 'Hapus Akun', () => context.comingSoon('Hapus Akun')),
        ]),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            if (app.signedIn)
              AppButton.outline(
                'Keluar',
                icon: 'logout',
                onPressed: () => _signOut(context),
              ),
            Text(
              'Versi 1.0.0',
              textAlign: TextAlign.center,
              style: AppText.caption.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _account(BuildContext context, AppState app) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return Row(
      spacing: AppSpace.md,
      children: [
        ProfileAvatar(photo: app.signedIn ? app.photo : null, size: 64),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.xs,
            children: [
              Text(
                app.signedIn ? app.name : 'Kamu belum masuk',
                style: AppText.subtitle.copyWith(color: colors.textPrimary),
              ),
              if (app.signedIn) ...[
                Text(app.email, style: caption),
                Text(app.phone, style: caption),
              ] else
                Text('Masuk buat booking dan simpan studio.', style: caption),
            ],
          ),
        ),
        if (app.signedIn)
          AppIconButton(
            'pencil',
            label: 'Edit Profil',
            onPressed: () => context.push(const EditProfilePage()),
          ),
      ],
    );
  }
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.photo, required this.size});

  final String? photo;
  final double size;

  @override
  Widget build(BuildContext context) => photo == null
      ? AvatarCircle(size: size)
      : CircleAvatar(radius: size / 2, backgroundImage: AssetImage(photo!));
}
