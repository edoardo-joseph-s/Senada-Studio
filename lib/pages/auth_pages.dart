import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/agree_row.dart';
import '../widgets/app_button.dart';
import '../widgets/app_page.dart';
import '../widgets/app_text_field.dart';
import '../widgets/overlays.dart';
import 'navigation.dart';

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _google() async {
    final done = await context.attempt(context.app.login.signInWithGoogle);
    if (done && mounted) Navigator.pop(context);
  }

  Future<void> _submit() async {
    final login = context.app.login;
    final done = await context.attempt(
      () => login.signIn(_email.text.trim(), _password.text),
    );
    if (!done || !mounted) return;
    if (login.verified) {
      Navigator.pop(context);
    } else {
      context.replace(const VerifyEmailPage());
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready =
        _emailPattern.hasMatch(_email.text.trim()) && _password.text.isNotEmpty;
    return AppPage(
      title: 'Masuk',
      bottom: AppButton('Masuk', onPressed: ready ? _submit : null),
      children: [
        Text(
          'Booking studio musik per jam, bayar pakai QRIS',
          style: AppText.display.copyWith(color: context.colors.textPrimary),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.lg,
          children: [
            _EmailField(_email, onChanged: () => setState(() {})),
            _PasswordField(
              'Kata Sandi',
              _password,
              onChanged: () => setState(() {}),
              onSubmitted: ready ? _submit : null,
            ),
            AppButton(
              'Lupa Kata Sandi?',
              style: AppButtonStyle.text,
              onPressed: () => context.push(const ForgotPasswordPage()),
            ),
            AppButton.outline('Masuk dengan Google', onPressed: _google),
            AppButton.outline(
              'Belum punya akun? Daftar',
              onPressed: () => context.replace(const RegisterPage()),
            ),
          ],
        ),
      ],
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _repeated = TextEditingController();
  bool _agreed = false;

  @override
  void dispose() {
    for (final field in [_name, _email, _password, _repeated]) {
      field.dispose();
    }
    super.dispose();
  }

  void _changed() => setState(() {});

  Future<void> _submit() async {
    final app = context.app;
    final done = await context.attempt(
      () => app.login.register(
        _name.text.trim(),
        _email.text.trim(),
        _password.text,
      ),
    );
    if (!done || !mounted) return;
    app.agreedAtSignUp = true;
    context.replace(const VerifyEmailPage());
  }

  @override
  Widget build(BuildContext context) {
    final mismatch =
        _repeated.text.isNotEmpty && _repeated.text != _password.text;
    final ready =
        _name.text.trim().isNotEmpty &&
        _emailPattern.hasMatch(_email.text.trim()) &&
        _password.text.length >= 8 &&
        _repeated.text == _password.text &&
        _agreed;
    return AppPage(
      title: 'Daftar',
      bottom: AppButton('Daftar', onPressed: ready ? _submit : null),
      children: [
        Text(
          'Bikin akun buat booking studio musik',
          style: AppText.display.copyWith(color: context.colors.textPrimary),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.lg,
          children: [
            AppTextField(
              label: 'Nama Lengkap',
              hint: 'Ketik nama kamu',
              icon: 'profile',
              controller: _name,
              maxLength: 60,
              onChanged: (_) => _changed(),
            ),
            _EmailField(_email, onChanged: _changed),
            _PasswordField(
              'Kata Sandi',
              _password,
              help: 'Minimal 8 karakter.',
              onChanged: _changed,
            ),
            _PasswordField(
              'Ulangi Kata Sandi',
              _repeated,
              error: mismatch ? 'Kata sandinya belum sama.' : null,
              onChanged: _changed,
            ),
            AgreeRow(
              'Aku setuju dengan Syarat & Ketentuan dan Kebijakan Privasi.',
              value: _agreed,
              onChanged: (value) => setState(() => _agreed = value),
            ),
            AppButton(
              'Baca Syarat & Ketentuan',
              style: AppButtonStyle.text,
              onPressed: context.openTerms,
            ),
            AppButton.outline(
              'Sudah punya akun? Masuk',
              onPressed: () => context.replace(const LoginPage()),
            ),
          ],
        ),
      ],
    );
  }
}

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final done = await context.attempt(
      () => context.app.login.sendPasswordReset(email),
    );
    if (!done || !mounted) return;
    Navigator.pop(context);
    context.toast('Kalau terdaftar, tautannya dikirim ke $email');
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Lupa Kata Sandi',
      bottom: AppButton(
        'Kirim Tautan',
        onPressed: _emailPattern.hasMatch(_email.text.trim()) ? _submit : null,
      ),
      children: [
        Text(
          'Ketik email akunmu. Kami kirim tautan buat bikin kata sandi baru.',
          style: AppText.body.copyWith(color: context.colors.textSecondary),
        ),
        _EmailField(_email, onChanged: () => setState(() {})),
      ],
    );
  }
}

/// Menunggu tautan di email dibuka. Sesudah itu baru bisa memakai akunnya.
class VerifyEmailPage extends StatelessWidget {
  const VerifyEmailPage({super.key});

  Future<void> _check(BuildContext context) async {
    final app = context.app;
    final done = await context.attempt(() async {
      await app.login.reload();
      if (app.login.verified) await app.restart();
    });
    if (!done || !context.mounted) return;
    if (app.login.verified) {
      Navigator.pop(context);
      context.toast('Email terverifikasi');
    } else {
      context.toast('Email kamu belum diverifikasi', icon: 'info');
    }
  }

  Future<void> _resend(BuildContext context) async {
    if (await context.attempt(context.app.login.sendVerification) &&
        context.mounted) {
      context.toast('Tautan dikirim ulang');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return AppPage(
      title: 'Verifikasi Email',
      bottom: AppButton('Sudah Verifikasi', onPressed: () => _check(context)),
      children: [
        MessageText(
          title: 'Cek email kamu',
          message:
              'Buka tautan yang kami kirim ke ${app.email}, lalu balik ke '
              'sini. Kalau nggak ada, cek folder spam.',
        ),
        AppButton.outline('Kirim Ulang', onPressed: () => _resend(context)),
        AppButton(
          'Pakai Akun Lain',
          style: AppButtonStyle.text,
          onPressed: () async {
            await app.login.signOut();
            if (context.mounted) context.replace(const LoginPage());
          },
        ),
      ],
    );
  }
}

class _EmailField extends StatelessWidget {
  const _EmailField(this.controller, {required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => AppTextField(
    label: 'Email',
    hint: 'Ketik email kamu',
    icon: 'email',
    controller: controller,
    keyboardType: TextInputType.emailAddress,
    onChanged: (_) => onChanged(),
  );
}

class _PasswordField extends StatefulWidget {
  const _PasswordField(
    this.label,
    this.controller, {
    required this.onChanged,
    this.onSubmitted,
    this.help,
    this.error,
  });

  final String label;
  final TextEditingController controller;
  final VoidCallback onChanged;
  final VoidCallback? onSubmitted;
  final String? help;
  final String? error;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) => AppTextField(
    label: widget.label,
    hint: 'Ketik kata sandi',
    icon: 'lock',
    controller: widget.controller,
    obscure: !_shown,
    help: widget.help,
    error: widget.error,
    trailing: AppIconButton(
      'eye',
      label: _shown ? 'Sembunyikan kata sandi' : 'Tampilkan kata sandi',
      onPressed: () => setState(() => _shown = !_shown),
    ),
    onChanged: (_) => widget.onChanged(),
    onSubmitted: (_) => widget.onSubmitted?.call(),
  );
}
