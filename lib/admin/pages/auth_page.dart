import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/agree_row.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/overlays.dart';
import '../admin_state.dart';
import '../widgets/panel_parts.dart';

enum _Step { signIn, forgot, invited, linkSent }

/// Masuk, lupa kata sandi, dan undangan. Yang diundang membuat kata sandinya
/// lewat tautan di email, sama seperti yang lupa kata sandi.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  var _step = _Step.signIn;
  var _email = '';
  var _password = '';
  var _remember = true;

  void _go(_Step step) => setState(() {
    _step = step;
    _password = '';
  });

  // Enter bisa ditekan sebelum tombolnya aktif, jadi isinya dicek lagi.
  bool get _canSignIn => isEmail(_email) && _password.isNotEmpty;

  Future<void> _signIn() async {
    if (!_canSignIn) return;
    final login = context.admin.login;
    await context.attempt(
      () => login.signIn(_email.trim(), _password, remember: _remember),
    );
  }

  Future<void> _sendLink() async {
    if (!isEmail(_email)) return;
    final login = context.admin.login;
    final sent = await context.attempt(
      () => login.sendPasswordReset(_email.trim()),
    );
    if (sent && mounted) _go(_Step.linkSent);
  }

  Future<void> _checkVerified() async {
    final admin = context.admin;
    await context.attempt(admin.refreshVerified);
    if (mounted && !admin.login.verified) {
      context.toast('Emailnya belum diverifikasi', icon: 'info');
    }
  }

  Future<void> _resend() async {
    final login = context.admin.login;
    if (await context.attempt(login.sendVerification) && mounted) {
      context.toast('Email verifikasi terkirim');
    }
  }

  @override
  Widget build(BuildContext context) {
    final login = context.admin.login;
    return Scaffold(
      backgroundColor: AppColors.authBackground,
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.maxWidth,
              minHeight: constraints.maxHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.xl,
                vertical: 48,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: AppSpace.xxl,
                children: [
                  // Menahan form di tengah ruang di atas keterangan bawah.
                  const SizedBox.shrink(),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      spacing: AppSpace.xl,
                      children: [
                        SvgPicture.asset(
                          'assets/icons/logo.svg',
                          width: 48,
                          height: 48,
                          semanticsLabel: 'Senada Studio',
                        ),
                        Column(
                          key: ValueKey((_step, login.email)),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: AppSpace.screen,
                          children: _form(context),
                        ),
                      ],
                    ),
                  ),
                  if (_step == _Step.signIn && login.email == null)
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpace.xs,
                      children: [
                        const PanelCaption('Akses panel cuma lewat undangan.'),
                        PanelLink(
                          'Punya undangan?',
                          small: true,
                          onTap: () => _go(_Step.invited),
                        ),
                      ],
                    )
                  else
                    const SizedBox.shrink(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _button(String label, VoidCallback? onPressed) =>
      AppButton(label, onPressed: onPressed);

  Widget _emailField(VoidCallback onSubmitted) => PanelField(
    'Email',
    text: _email,
    hint: 'nama@email.example',
    onChanged: (text) => setState(() => _email = text),
    onSubmitted: onSubmitted,
  );

  List<Widget> _form(BuildContext context) {
    final admin = context.admin;
    final login = admin.login;
    final email = login.email;
    if (email != null && !admin.opening) return _blocked(admin, email);
    final back = AppButton(
      'Kembali ke Masuk',
      style: AppButtonStyle.text,
      onPressed: () => _go(_Step.signIn),
    );
    return switch (_step) {
      _Step.signIn => [
        const AuthTitle.centered(
          'Selamat Datang Pengelola',
          'Pakai email yang terdaftar di undanganmu.',
        ),
        _emailField(_signIn),
        PanelField(
          'Kata sandi',
          obscure: true,
          onChanged: (text) => setState(() => _password = text),
          onSubmitted: _signIn,
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.md,
          runSpacing: AppSpace.md,
          children: [
            AgreeRow(
              'Ingat perangkat ini 30 hari',
              inline: true,
              value: _remember,
              onChanged: (value) => setState(() => _remember = value),
            ),
            PanelLink('Lupa kata sandi?', onTap: () => _go(_Step.forgot)),
          ],
        ),
        _button('Masuk', _canSignIn ? _signIn : null),
      ],
      _Step.forgot => [
        const AuthTitle.centered(
          'Lupa kata sandi',
          'Kami kirim tautan buat bikin kata sandi baru.',
        ),
        _emailField(_sendLink),
        _button('Kirim Tautan', isEmail(_email) ? _sendLink : null),
        back,
      ],
      _Step.invited => [
        const AuthTitle.centered(
          'Punya undangan?',
          'Isi email yang diundang. Kami kirim tautan buat bikin kata sandinya.',
        ),
        _emailField(_sendLink),
        _button('Kirim Tautan', isEmail(_email) ? _sendLink : null),
        back,
      ],
      _Step.linkSent => [
        const AuthTitle.centered(
          'Cek email kamu',
          'Kalau emailnya terdaftar, tautannya sudah kami kirim. Bikin kata '
              'sandi baru di sana, lalu masuk lagi.',
          icon: 'check',
        ),
        AppButton.outline('Kirim Ulang', onPressed: _sendLink),
        back,
      ],
    };
  }

  /// Sudah masuk, tapi panelnya belum bisa dibuka.
  List<Widget> _blocked(AdminState admin, String email) {
    final leave = AppButton(
      'Pakai Akun Lain',
      style: AppButtonStyle.text,
      onPressed: () {
        _go(_Step.signIn);
        admin.login.signOut();
      },
    );
    if (!admin.login.verified) {
      return [
        AuthTitle.centered(
          'Verifikasi email kamu',
          'Buka tautan yang kami kirim ke $email, lalu kembali ke sini.',
          icon: 'lock',
        ),
        _button('Sudah Diverifikasi', _checkVerified),
        AppButton.outline('Kirim Ulang', onPressed: _resend),
        leave,
      ];
    }
    if (admin.blockedReason case final reason?) {
      return [
        AuthTitle.centered('Akun ini lagi diblokir', '$reason.', icon: 'lock'),
        leave,
      ];
    }
    return [
      AuthTitle.centered(
        'Akun ini nggak punya akses ke panel',
        '$email terdaftar sebagai penyewa. Untuk booking studio, pakai '
            'aplikasi Senada Studio di HP.',
        icon: 'lock',
      ),
      const PanelNote(
        'Kerja di studio atau Tim Senada? Minta undangan ke pemilik studio '
        'atau admin utama.',
      ),
      leave,
    ];
  }
}

class AuthTitle extends StatelessWidget {
  const AuthTitle(this.title, this.text, {super.key})
    : icon = null,
      centered = false;

  /// Rata tengah di halaman masuk, dengan [icon] bila perlu.
  const AuthTitle.centered(this.title, this.text, {super.key, this.icon})
    : centered = true;

  final String title;
  final String text;
  final String? icon;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final align = centered ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      spacing: AppSpace.sm,
      children: [
        if (icon != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.md),
            child: CircleAvatar(
              radius: 28,
              backgroundColor: colors.accentSubtle,
              child: AppIcon(icon!, color: colors.accentText),
            ),
          ),
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: align,
            style: AppText.display.copyWith(color: colors.textPrimary),
          ),
        ),
        Text(
          text,
          textAlign: align,
          style: AppText.body.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }
}
