import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../widgets/panel_parts.dart';

enum _Step { signIn, forgot, linkSent }

/// Masuk dan lupa kata sandi. Yang diundang membuat kata sandinya lewat tautan
/// di email, jadi tidak ada halaman khusus undangan.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  var _step = _Step.signIn;
  var _email = '';
  var _password = '';

  void _go(_Step step) => setState(() {
    _step = step;
    _password = '';
  });

  // Enter bisa ditekan sebelum tombolnya aktif, jadi isinya dicek lagi.
  bool get _canSignIn => isEmail(_email) && _password.isNotEmpty;

  Future<void> _signIn() async {
    if (!_canSignIn) return;
    final login = context.admin.login;
    await context.attempt(() => login.signIn(_email.trim(), _password));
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
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide) const Expanded(flex: 4, child: _Photo()),
          Expanded(
            flex: 5,
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.xl,
                      vertical: 48,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      spacing: AppSpace.xxl,
                      children: [
                        const SenadaLogo(),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: Column(
                            key: ValueKey((_step, context.admin.login.email)),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpace.screen,
                            children: _form(context),
                          ),
                        ),
                        const PanelCaption(
                          'Akses panel cuma lewat undangan. Tautannya ada di '
                          'email kamu.',
                          align: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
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
        const AuthTitle(
          'Masuk ke panel',
          'Pakai email yang terdaftar di undanganmu.',
        ),
        _emailField(_signIn),
        PanelField(
          'Kata sandi',
          obscure: true,
          onChanged: (text) => setState(() => _password = text),
          onSubmitted: _signIn,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: PanelLink('Lupa kata sandi?', onTap: () => _go(_Step.forgot)),
        ),
        _button('Masuk', _canSignIn ? _signIn : null),
      ],
      _Step.forgot => [
        const AuthTitle(
          'Lupa kata sandi',
          'Kami kirim tautan buat bikin kata sandi baru.',
        ),
        _emailField(_sendLink),
        _button('Kirim Tautan', isEmail(_email) ? _sendLink : null),
        back,
      ],
      _Step.linkSent => [
        const AuthTitle(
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
        AuthTitle(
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
        AuthTitle('Akun ini lagi diblokir', '$reason.', icon: 'lock'),
        leave,
      ];
    }
    return [
      AuthTitle(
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
  const AuthTitle(this.title, this.text, {super.key, this.icon});

  final String title;
  final String text;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
            style: AppText.display.copyWith(color: colors.textPrimary),
          ),
        ),
        Text(text, style: AppText.body.copyWith(color: colors.textSecondary)),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/home/banner_jadwal.jpg',
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            color: AppColors.light.overlay,
            padding: const EdgeInsets.all(AppSpace.xxl),
            child: Text(
              'Kelola booking, studio, dan pembayaran dari satu tempat.',
              style: AppText.title.copyWith(color: AppColors.alwaysLight),
            ),
          ),
        ),
      ],
    );
  }
}
