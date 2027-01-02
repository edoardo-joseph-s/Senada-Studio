import 'package:material_ui/material_ui.dart';

import '../data/api.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_page.dart';
import '../widgets/app_text_field.dart';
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
    if (confirmed && context.mounted) await context.app.login.signOut();
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final deleted = await showAppSheet<bool>(
      context,
      title: 'Hapus Akun',
      largeTitle: true,
      child: const _DeleteAccount(),
    );
    if (deleted == true && context.mounted) {
      context.goHome();
      context.toast('Akun kamu sudah dihapus');
    }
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
            if (!app.signedIn) AppButton('Masuk', onPressed: context.signIn),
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
          if (app.signedIn)
            row('trash', 'Hapus Akun', () => _deleteAccount(context)),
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
                if (app.phone.isNotEmpty) Text(app.phone, style: caption),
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
      : CircleAvatar(
          radius: size / 2,
          backgroundImage: NetworkImage(photoUrl(photo!)),
          onBackgroundImageError: (_, _) {},
        );
}

class _DeleteAccount extends StatefulWidget {
  const _DeleteAccount();

  @override
  State<_DeleteAccount> createState() => _DeleteAccountState();
}

class _DeleteAccountState extends State<_DeleteAccount> {
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    try {
      await context.app.deleteAccount(_password.text);
      if (mounted) Navigator.pop(context, true);
    } on ApiError catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPassword = context.app.login.hasPassword;
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        Text(
          'Profil, ulasan, dan favorit kamu dihapus permanen. Uang pesanan yang '
          'masih aktif hangus.',
          style: AppText.body.copyWith(color: colors.textSecondary),
        ),
        if (hasPassword)
          AppTextField(
            label: 'Kata Sandi',
            hint: 'Ketik kata sandi buat lanjut',
            icon: 'lock',
            obscure: true,
            controller: _password,
            error: _error,
            onChanged: (_) => setState(() => _error = null),
          )
        else
          Text(
            _error ?? 'Kamu bakal diminta masuk dengan Google lagi.',
            style: AppText.caption.copyWith(
              color: _error == null ? colors.textSecondary : colors.error,
            ),
          ),
        AppButton(
          'Hapus Akun Permanen',
          onPressed: hasPassword && _password.text.isEmpty ? null : _delete,
        ),
      ],
    );
  }
}
