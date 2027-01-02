import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../../widgets/photo.dart';
import '../admin_state.dart';
import 'panel_dialog.dart';
import 'panel_parts.dart';

/// Mengundang anggota tim Senada atau staf studio.
Future<void> inviteMember(
  BuildContext context, {
  required String title,
  String? text,
  required String emailLabel,
  required String hint,
  required Map<PanelRole, String?> roles,
}) async {
  final admin = context.admin;
  var email = '';
  var role = roles.keys.first;
  bool taken() =>
      admin.members.any((m) => m.email == email.trim().toLowerCase());
  final sent = await showPanelDialog(
    context,
    title: title,
    text: text,
    confirm: 'Kirim Undangan',
    canConfirm: () => isEmail(email) && !taken(),
    children: (_, update) => [
      PanelField(
        emailLabel,
        hint: hint,
        error: taken() ? 'Email ini sudah terdaftar.' : null,
        onChanged: (value) {
          email = value;
          update();
        },
      ),
      RadioRows(
        {
          for (final MapEntry(key: role, value: text) in roles.entries)
            role: (role.label, text),
        },
        label: 'Peran',
        selected: role,
        onChanged: (value) {
          role = value;
          update();
        },
      ),
    ],
  );
  if (!sent || !context.mounted) return;
  if (await context.attempt(() => admin.invite(email, role)) &&
      context.mounted) {
    context.toast('Undangan terkirim');
  }
}

enum _Choice { save, revoke }

/// Mengganti peran atau mencabut akses satu anggota.
Future<void> manageMember(
  BuildContext context,
  PanelMember member, {
  required List<PanelRole> roles,
}) async {
  final admin = context.admin;
  final own = member.email == admin.account!.email;
  final fixed = own || member.role == PanelRole.owner;
  var role = member.role;
  _Choice? choice;
  await showPanelDialog(
    context,
    title: 'Kelola akses',
    width: 560,
    confirm: fixed ? null : 'Simpan Peran',
    cancel: fixed ? 'Tutup' : 'Batal',
    canConfirm: () => role != member.role,
    onConfirm: () {
      choice = _Choice.save;
      return true;
    },
    children: (dialog, update) => [
      Row(
        spacing: AppSpace.md,
        children: [
          InitialsAvatar(initialsOf(member.email), size: 44),
          Expanded(child: TwoLines(member.email, member.role.label)),
        ],
      ),
      if (fixed)
        PanelNote(
          member.role == PanelRole.owner
              ? 'Pemilik nggak bisa dihapus dari sini. Hubungi tim Senada '
                    'kalau mau ganti pemilik.'
              : 'Ini akunmu sendiri. Peranmu cuma bisa diganti admin utama '
                    'lain.',
        )
      else ...[
        RadioRows(
          {for (final role in roles) role: (role.label, null)},
          label: 'Peran baru',
          selected: role,
          onChanged: (value) {
            role = value;
            update();
          },
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: PanelLink(
            'Cabut akses',
            onTap: () {
              choice = _Choice.revoke;
              Navigator.pop(dialog);
            },
          ),
        ),
      ],
    ],
  );
  if (choice == null || !context.mounted) return;
  if (choice == _Choice.save) {
    if (await context.attempt(() => admin.setRole(member.email, role)) &&
        context.mounted) {
      context.toast('Peran diganti');
    }
    return;
  }
  final confirmed = await showPanelDialog(
    context,
    title: 'Cabut akses?',
    text:
        'Dia langsung keluar dari panel dan nggak bisa masuk lagi. Catatan '
        'aktivitasnya tetap tersimpan.',
    confirm: 'Cabut Akses',
    cancel: 'Nggak Jadi',
    width: 460,
    children: (_, _) => [
      PanelText('${member.email} · ${member.role.label}', strong: true),
    ],
  );
  if (!confirmed || !context.mounted) return;
  if (await context.attempt(() => admin.removeMember(member)) &&
      context.mounted) {
    context.toast('Akses dicabut');
  }
}

/// Nama dan kata sandi akun sendiri.
class SecurityCard extends StatelessWidget {
  const SecurityCard({super.key});

  Future<void> _rename(BuildContext context) async {
    final admin = context.admin;
    var name = admin.account!.name;
    final confirmed = await showPanelDialog(
      context,
      title: 'Ganti nama',
      text: 'Nama ini tercatat di setiap tindakanmu.',
      confirm: 'Simpan',
      width: 440,
      canConfirm: () => name.trim().isNotEmpty,
      children: (_, update) => [
        PanelField(
          'Nama lengkap',
          text: name,
          maxLength: 100,
          onChanged: (text) {
            name = text;
            update();
          },
        ),
      ],
    );
    if (!confirmed || !context.mounted) return;
    if (await context.attempt(() => admin.rename(name)) && context.mounted) {
      context.toast('Perubahan disimpan');
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final account = admin.account!;
    return PanelCard(
      title: 'Nama dan keamanan',
      children: [
        SettingRow(
          'Nama',
          account.name,
          PanelButton.outline('Ganti Nama', onPressed: () => _rename(context)),
        ),
        const Divider(),
        SettingRow(
          'Kata sandi',
          'Tautannya dikirim ke email kamu',
          PanelButton.outline(
            'Ganti Kata Sandi',
            onPressed: () => sendPasswordLink(context, account.email),
          ),
        ),
      ],
    );
  }
}

Future<void> sendPasswordLink(BuildContext context, String email) async {
  final login = context.admin.login;
  if (await context.attempt(() => login.sendPasswordReset(email)) &&
      context.mounted) {
    context.toast('Tautan kata sandi terkirim');
  }
}

/// Nama, keterangan, dan tombol atau saklar di kanannya.
class SettingRow extends StatelessWidget {
  const SettingRow(this.title, this.text, this.action, {super.key});

  final String title;
  final String text;
  final Widget action;

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.lg,
    children: [
      Expanded(child: TwoLines(title, text)),
      action,
    ],
  );
}

/// Foto KTP. Cuma terbuka untuk pemiliknya dan tim Senada.
class IdPhoto extends StatefulWidget {
  const IdPhoto(this.path, {super.key, this.width, this.height});

  final String? path;
  final double? width;
  final double? height;

  @override
  State<IdPhoto> createState() => _IdPhotoState();
}

class _IdPhotoState extends State<IdPhoto> {
  late final _headers = context.admin.api.authHeaders();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _headers,
    builder: (_, headers) => Photo(
      headers.hasData ? widget.path : null,
      width: widget.width,
      height: widget.height,
      headers: headers.data,
    ),
  );
}
