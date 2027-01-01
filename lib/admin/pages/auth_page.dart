import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../data/panel_accounts.dart';
import '../studio/partner_page.dart';
import '../widgets/panel_parts.dart';

enum _Step {
  signIn,
  code,
  noAccess,
  forgot,
  linkSent,
  newPassword,
  passwordSaved,
  linkExpired,
  invite,
  partner,
  activate,
}

/// Masuk, lupa kata sandi, dan terima undangan.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  var _step = _Step.signIn;
  var _email = '';
  var _password = '';
  var _repeated = '';
  var _name = '';
  var _code = '';
  var _remember = false;
  String? _error;
  PanelInvite _invite = teamInvite;

  void _go(_Step step) => setState(() {
    _step = step;
    _password = _repeated = _code = '';
    _error = null;
  });

  bool get _canSignIn => _email.trim().isNotEmpty && _password.isNotEmpty;
  bool get _canVerify => _code.length == 6 && _error == null;

  // Enter bisa ditekan sebelum tombolnya sempat aktif, jadi isinya dicek lagi.
  void _signIn() {
    if (!_canSignIn) return;
    final admin = context.admin;
    switch (admin.checkPassword(_email, _password)) {
      case SignInResult.ok when admin.isRemembered(_email):
        admin.signIn(admin.accountOf(_email)!);
      case SignInResult.ok:
        _go(_Step.code);
      case SignInResult.noAccess:
        _go(_Step.noAccess);
      case SignInResult.wrong:
        setState(
          () => _error =
              'Email atau kata sandi salah. '
              'Sisa ${admin.attemptsLeft(_email)} percobaan.',
        );
      case SignInResult.locked:
        setState(
          () => _error =
              'Terlalu banyak percobaan. Bikin kata sandi baru lewat '
              'Lupa kata sandi.',
        );
    }
  }

  void _verify(PanelAccount account) {
    if (!_canVerify) return;
    if (_code == temporaryCode) {
      context.admin.signIn(account, remember: _remember);
    } else {
      setState(
        () => _error =
            'Kode salah atau sudah kedaluwarsa. Tunggu kode baru, lalu coba '
            'lagi.',
      );
    }
  }

  /// Simpan kata sandi kalau syaratnya terpenuhi.
  void _savePassword(String email, _Step next) {
    final problem = passwordProblem(_password, _repeated);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    context.admin.setPassword(email, _password);
    _go(next);
  }

  @override
  Widget build(BuildContext context) {
    if (_step == _Step.partner) return PartnerShell(children: _form(context));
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
                            key: ValueKey(_step),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpace.screen,
                            children: _form(context),
                          ),
                        ),
                        _footer(),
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

  Widget _footer() => Wrap(
    alignment: WrapAlignment.center,
    spacing: AppSpace.xs,
    children: [
      const PanelCaption('Akses panel cuma lewat undangan.'),
      PanelLink(
        'Punya undangan?',
        small: true,
        onTap: () {
          final invite = context.admin.inviteFor(_email);
          if (invite == null) {
            context.toast('Nggak ada undangan untuk email ini', icon: 'info');
            return;
          }
          _invite = invite;
          _name = _invite.account.name;
          _go(
            invite.account.role == PanelRole.owner
                ? _Step.partner
                : _Step.invite,
          );
        },
      ),
    ],
  );

  Widget _button(String label, VoidCallback? onPressed) =>
      AppButton(label, onPressed: onPressed);

  Widget _textButton(String label, _Step step) =>
      AppButton(label, style: AppButtonStyle.text, onPressed: () => _go(step));

  Widget _emailField({VoidCallback? onSubmitted}) => PanelField(
    'Email',
    text: _email,
    hint: 'nama@email.example',
    onChanged: (text) => setState(() => _email = text),
    onSubmitted: onSubmitted,
  );

  Widget _passwordField(String label, {String? error, VoidCallback? onDone}) =>
      PanelField(
        label,
        obscure: true,
        error: error,
        onChanged: (text) => setState(() {
          _password = text;
          _error = null;
        }),
        onSubmitted: onDone,
      );

  List<Widget> _newPasswordFields(VoidCallback onDone) => [
    _passwordField('Kata sandi baru'),
    PanelField(
      'Ulangi kata sandi',
      obscure: true,
      error: _error,
      onChanged: (text) => setState(() {
        _repeated = text;
        _error = null;
      }),
      onSubmitted: onDone,
    ),
    const PanelCaption('Minimal 10 karakter, pakai huruf dan angka.'),
  ];

  Widget _codeInput(VoidCallback onDone) => _CodeInput(
    error: _error,
    onChanged: (code) => setState(() {
      _code = code;
      _error = null;
    }),
    onSubmitted: onDone,
  );

  List<Widget> _form(BuildContext context) {
    switch (_step) {
      case _Step.signIn:
        return [
          const AuthTitle(
            'Masuk ke panel',
            'Pakai email yang terdaftar di undanganmu.',
          ),
          _emailField(onSubmitted: _signIn),
          _passwordField('Kata sandi', error: _error, onDone: _signIn),
          Row(
            spacing: AppSpace.md,
            children: [
              Expanded(
                flex: 3,
                child: CheckRow(
                  'Ingat perangkat ini 30 hari',
                  value: _remember,
                  onChanged: (value) => setState(() => _remember = value),
                ),
              ),
              Flexible(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: PanelLink(
                    'Lupa kata sandi?',
                    onTap: () => _go(_Step.forgot),
                  ),
                ),
              ),
            ],
          ),
          _button('Masuk', _canSignIn ? _signIn : null),
        ];
      case _Step.code:
        final account = context.admin.accountOf(_email)!;
        return [
          AuthTitle(
            'Masukkan kode',
            'Buka aplikasi autentikator, lalu ketik kode 6 digit untuk '
                '${account.email}.',
          ),
          _codeInput(() => _verify(account)),
          _button('Verifikasi', _canVerify ? () => _verify(account) : null),
          _textButton('Kembali ke Masuk', _Step.signIn),
        ];
      case _Step.noAccess:
        return [
          AuthTitle(
            'Akun ini nggak punya akses ke panel',
            '${_email.trim()} terdaftar sebagai penyewa. Untuk booking studio, '
                'pakai aplikasi Senada Studio di HP.',
            icon: 'lock',
          ),
          const PanelNote(
            'Kerja di studio atau Tim Senada? Minta undangan ke pemilik studio '
            'atau admin utama.',
          ),
          _button('Pakai Akun Lain', () {
            _email = '';
            _go(_Step.signIn);
          }),
        ];
      case _Step.forgot:
        final submit = isEmail(_email) ? () => _go(_Step.linkSent) : null;
        return [
          const AuthTitle(
            'Lupa kata sandi',
            'Kami kirim tautan buat bikin kata sandi baru. Tautannya berlaku '
                '30 menit.',
          ),
          _emailField(onSubmitted: submit),
          _button('Kirim Tautan', submit),
          _textButton('Kembali ke Masuk', _Step.signIn),
        ];
      case _Step.linkSent:
        // shortcut: emailnya belum benar-benar dikirim, jadi tautannya dibuka
        // dari sini. Hapus tombol Buka Tautan kalau backend sudah mengirim.
        return [
          const AuthTitle(
            'Cek email kamu',
            'Kalau emailnya terdaftar, tautannya sudah kami kirim. Tautan '
                'berlaku 30 menit.',
            icon: 'check',
          ),
          _button('Buka Tautan', () => _go(_Step.newPassword)),
          AppButton.outline(
            'Kirim Ulang',
            onPressed: () => context.toast('Tautan kata sandi terkirim'),
          ),
          _textButton('Kembali ke Masuk', _Step.signIn),
        ];
      case _Step.newPassword:
        void submit() => _savePassword(_email, _Step.passwordSaved);
        return [
          const AuthTitle(
            'Bikin kata sandi baru',
            'Setelah disimpan, kamu keluar dari semua perangkat lain.',
          ),
          ..._newPasswordFields(submit),
          _button('Simpan Kata Sandi', submit),
          _textButton('Tautannya nggak bisa dibuka?', _Step.linkExpired),
        ];
      case _Step.passwordSaved:
        return [
          const AuthTitle(
            'Kata sandi sudah diganti',
            'Masuk lagi pakai kata sandi yang baru.',
            icon: 'check',
          ),
          _button('Masuk', () => _go(_Step.signIn)),
        ];
      case _Step.linkExpired:
        return [
          const AuthTitle(
            'Tautan ini sudah nggak berlaku',
            'Tautan kata sandi berlaku 30 menit, undangan berlaku 3 hari. '
                'Minta yang baru, ya.',
            icon: 'warning',
          ),
          _button('Minta Tautan Baru', () => _go(_Step.forgot)),
          _textButton('Kembali ke Masuk', _Step.signIn),
        ];
      case _Step.invite:
        final account = _invite.account;
        void submit() {
          if (_name.trim().isNotEmpty) {
            _savePassword(account.email, _Step.activate);
          }
        }
        return [
          AuthTitle(
            'Gabung ke ${_invite.place}',
            '${_invite.from} mengundangmu sebagai ${account.role.label}.',
          ),
          InputLocked('Email', account.email),
          PanelField(
            'Nama lengkap',
            text: _name,
            onChanged: (text) => setState(() => _name = text),
          ),
          ..._newPasswordFields(submit),
          _button('Terima Undangan', _name.trim().isEmpty ? null : submit),
          _textButton('Undangannya kedaluwarsa?', _Step.linkExpired),
        ];
      case _Step.partner:
        final account = _invite.account;
        void submit() {
          if (_name.trim().isEmpty) return;
          _repeated = _password;
          _savePassword(account.email, _Step.activate);
        }
        return [
          partnerWelcome,
          PanelCard(
            title: 'Bikin akun pengelola',
            children: [
              InputLocked('Email', account.email),
              PanelField(
                'Nama lengkap',
                text: _name,
                hint: 'Nama sesuai KTP',
                onChanged: (text) => setState(() => _name = text),
              ),
              _passwordField('Kata sandi', error: _error, onDone: submit),
              const PanelCaption('Minimal 10 karakter, pakai huruf dan angka.'),
            ],
          ),
          const PreparationCard(),
          ToolRow(
            start: [
              PanelButton(
                'Undangannya kedaluwarsa?',
                style: AppButtonStyle.text,
                onPressed: () => _go(_Step.linkExpired),
              ),
            ],
            end: [
              PanelButton(
                'Mulai Isi Data',
                onPressed: _name.trim().isEmpty ? null : submit,
              ),
            ],
          ),
        ];
      case _Step.activate:
        final invited = _invite.account;
        final account = PanelAccount(_name.trim(), invited.email, invited.role);
        return [
          const AuthTitle(
            'Aktifkan verifikasi 2 langkah',
            'Pindai kode ini di aplikasi autentikator, lalu ketik 6 digit yang '
                'muncul.',
          ),
          const _AuthenticatorSetup(),
          _codeInput(() => _verify(account)),
          _button(
            'Aktifkan dan Masuk',
            _canVerify ? () => _verify(account) : null,
          ),
        ];
    }
  }
}

/// Nilai yang tidak bisa diganti, mis. email di undangan.
class InputLocked extends StatelessWidget {
  const InputLocked(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        Text(label, style: AppText.label.copyWith(color: colors.textPrimary)),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.md,
          ),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(AppRadius.field),
          ),
          child: Text(
            value,
            style: AppText.body.copyWith(color: colors.textPrimary),
          ),
        ),
      ],
    );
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

/// Enam kotak angka di atas satu kolom isian yang tidak terlihat.
class _CodeInput extends StatefulWidget {
  const _CodeInput({
    required this.error,
    required this.onChanged,
    required this.onSubmitted,
  });

  final String? error;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  State<_CodeInput> createState() => _CodeInputState();
}

class _CodeInputState extends State<_CodeInput> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final error = widget.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.sm,
      children: [
        Stack(
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([_controller, _focus]),
              builder: (context, _) {
                final code = _controller.text;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < 6; i++)
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.surface,
                          border: Border.all(
                            color: error != null
                                ? colors.error
                                : _focus.hasFocus && i == code.length
                                ? colors.accent
                                : colors.border,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.pin),
                        ),
                        child: Text(
                          i < code.length ? code[i] : '',
                          style: AppText.title.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                alwaysIncludeSemantics: true,
                child: TextField(
                  controller: _controller,
                  focusNode: _focus,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: const InputDecoration(labelText: 'Kode 6 digit'),
                  onChanged: widget.onChanged,
                  onSubmitted: (_) => widget.onSubmitted(),
                ),
              ),
            ),
          ],
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: AppText.caption.copyWith(color: colors.error),
            ),
          ),
      ],
    );
  }
}

class _AuthenticatorSetup extends StatelessWidget {
  const _AuthenticatorSetup();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      spacing: AppSpace.lg,
      children: [
        // shortcut: gambar pengganti. Tampilkan QR asli kalau kuncinya sudah
        // dibuat backend.
        Container(
          width: 160,
          height: 160,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(AppRadius.field),
          ),
          child: AppIcon('scan', color: colors.textPrimary, size: 72),
        ),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.xs,
            children: [
              PanelText('Nggak bisa memindai?', strong: true),
              PanelText(
                'Ketik kunci ini di aplikasinya:\nSNDA 4K2P 7QXM',
                muted: true,
              ),
            ],
          ),
        ),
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
          'assets/images/home/akustika_space.png',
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
