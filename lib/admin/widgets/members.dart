import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../admin_state.dart';
import '../data/panel_accounts.dart';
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
  bool taken() => admin.isMember(email);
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
  admin.invite(email, role);
  context.toast('Undangan terkirim');
}

enum _Choice { save, revoke }

/// Mengganti peran atau mencabut akses satu anggota.
Future<void> manageMember(
  BuildContext context,
  PanelMember member, {
  required List<PanelRole> roles,
}) async {
  final admin = context.admin;
  final account = member.account;
  final own = account.email == admin.account!.email;
  final fixed = own || account.role == PanelRole.owner;
  var role = account.role;
  _Choice? choice;
  await showPanelDialog(
    context,
    title: 'Kelola akses',
    width: 560,
    confirm: fixed ? null : 'Simpan Peran',
    cancel: fixed ? 'Tutup' : 'Batal',
    canConfirm: () => role != account.role,
    onConfirm: () {
      choice = _Choice.save;
      return true;
    },
    children: (dialog, update) => [
      Row(
        spacing: AppSpace.md,
        children: [
          InitialsAvatar(initialsOf(account.name), size: 44),
          Expanded(child: TwoLines(account.name, account.email)),
        ],
      ),
      InfoRow('Peran sekarang', account.role.label),
      if (fixed)
        PanelNote(
          account.role == PanelRole.owner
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
            member.invited ? 'Batalkan undangan' : 'Cabut akses',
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
    admin.changeRole(member, role);
    context.toast('Peran diganti');
    return;
  }
  final invited = member.invited;
  final confirmed = await showPanelDialog(
    context,
    title: invited ? 'Batalkan undangan?' : 'Cabut akses?',
    text: invited
        ? 'Tautan undangannya langsung nggak berlaku.'
        : 'Dia langsung keluar dari panel dan nggak bisa masuk lagi. Catatan '
              'aktivitasnya tetap tersimpan.',
    confirm: invited ? 'Batalkan Undangan' : 'Cabut Akses',
    cancel: 'Nggak Jadi',
    width: 460,
    children: (_, _) => [
      PanelText('${account.name} · ${account.role.label}', strong: true),
    ],
  );
  if (!confirmed || !context.mounted) return;
  admin.removeMember(member);
  context.toast(invited ? 'Undangan dibatalkan' : 'Akses dicabut');
}

/// Kata sandi dan verifikasi 2 langkah akun sendiri.
class SecurityCard extends StatelessWidget {
  const SecurityCard({super.key, required this.passwordChanged});

  final String passwordChanged;

  Future<void> _resetCode(BuildContext context) async {
    var code = '';
    String? error;
    final confirmed = await showPanelDialog(
      context,
      title: 'Pasang ulang verifikasi',
      text:
          'Hapus kode Senada yang lama di aplikasi autentikator, tambahkan '
          'lagi, lalu ketik kode barunya.',
      confirm: 'Aktifkan',
      width: 460,
      canConfirm: () => code.length == 6,
      onConfirm: () {
        if (code == temporaryCode) return true;
        error = 'Kode salah atau sudah kedaluwarsa.';
        return false;
      },
      children: (_, update) => [
        PanelField(
          'Kode autentikator',
          hint: '6 digit',
          number: true,
          maxLength: 6,
          error: error,
          onChanged: (text) {
            code = text;
            error = null;
            update();
          },
        ),
      ],
    );
    if (confirmed && context.mounted) {
      context.toast('Verifikasi 2 langkah aktif');
    }
  }

  @override
  Widget build(BuildContext context) => PanelCard(
    title: 'Keamanan',
    children: [
      SettingRow(
        'Kata sandi',
        passwordChanged,
        PanelButton.outline(
          'Ganti Kata Sandi',
          onPressed: () => context.toast('Tautan kata sandi terkirim'),
        ),
      ),
      const Divider(),
      SettingRow(
        'Verifikasi 2 langkah',
        'Wajib untuk semua yang membuka panel',
        PanelButton.outline(
          'Pasang Ulang',
          onPressed: () => _resetCode(context),
        ),
      ),
    ],
  );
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
