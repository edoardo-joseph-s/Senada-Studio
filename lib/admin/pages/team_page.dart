import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../widgets/members.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

final _teamRoles = PanelRole.values.where((role) => role.team).toList();

/// Anggota tim Senada dan hak aksesnya.
class TeamPage extends StatelessWidget {
  const TeamPage({super.key});

  static const _areas = {
    'Booking': PanelArea.booking,
    'Pembayaran, refund, pencairan': PanelArea.money,
    'Studio dan ulasan': PanelArea.studios,
    'Pengguna dan bantuan': PanelArea.users,
    'Area dan kategori': PanelArea.places,
    'Banner, notifikasi, konten': PanelArea.content,
    'Aturan, tim, dan log': PanelArea.rules,
  };

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final members = admin.members.where((m) => m.account.role.team).toList();
    final invited = members.where((m) => m.invited).length;
    return PanelScaffold(
      title: 'Tim & Akses',
      area: PanelArea.rules,
      children: [
        ToolRow(
          start: [
            PanelText(
              '${members.length - invited} anggota aktif'
              '${invited == 0 ? '' : ', $invited undangan menunggu'}',
              muted: true,
            ),
          ],
          end: [
            PanelButton(
              'Undang Anggota',
              onPressed: () => inviteMember(
                context,
                title: 'Undang anggota',
                text:
                    'Undangan berlaku 3 hari. Verifikasi 2 langkah wajib '
                    'diaktifkan saat pertama masuk.',
                emailLabel: 'Email kerja',
                hint: 'nama@senada.example',
                roles: const {
                  PanelRole.finance: null,
                  PanelRole.support: null,
                  PanelRole.partner: null,
                  PanelRole.admin: null,
                },
              ),
            ),
          ],
        ),
        PanelTable(
          columns: const [
            PanelColumn('Anggota'),
            PanelColumn('Peran', width: 150),
            PanelColumn('Verifikasi 2 langkah', width: 150),
            PanelColumn('Terakhir masuk', width: 150),
            PanelColumn('Status', width: 120),
          ],
          rows: [
            for (final m in members)
              PanelRow([
                TwoLines(m.account.name, m.account.email),
                m.account.role.label,
                m.invited
                    ? '—'
                    : m.twoStep
                    ? 'Aktif'
                    : 'Belum aktif',
                m.invited ? '—' : m.lastSignIn,
                m.invited
                    ? const StatusDot('Diundang', StatusKind.waiting)
                    : const StatusDot('Aktif', StatusKind.success),
              ], onTap: () => manageMember(context, m, roles: _teamRoles)),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.md,
          children: [
            const PanelHeading('Yang bisa dilakukan tiap peran'),
            PanelTable(
              columns: [
                const PanelColumn('Bagian'),
                for (final role in _teamRoles)
                  PanelColumn(role.label, width: 140),
              ],
              rows: [
                for (final MapEntry(key: name, value: area) in _areas.entries)
                  PanelRow([
                    name,
                    for (final role in _teamRoles)
                      _AccessLabel(role.access(area)),
                  ]),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _AccessLabel extends StatelessWidget {
  const _AccessLabel(this.access);

  final PanelAccess access;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (icon, color, label) = switch (access) {
      PanelAccess.edit => ('check', colors.success, 'Ubah'),
      PanelAccess.view => ('eye', colors.textSecondary, 'Lihat'),
      PanelAccess.none => ('close', colors.textMuted, 'Tidak ada'),
    };
    return Row(
      spacing: AppSpace.sm,
      children: [
        AppIcon(icon, color: color, size: 16),
        Flexible(child: PanelText(label, muted: access != PanelAccess.edit)),
      ],
    );
  }
}

/// Akun sendiri untuk tim Senada.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final account = admin.account!;
    return PanelScaffold(
      title: 'Akun saya',
      children: [
        TwoColumns(
          main: [
            PanelCard(
              title: 'Data diri',
              children: [
                Row(
                  spacing: AppSpace.lg,
                  children: [
                    InitialsAvatar(initialsOf(account.name), size: 56),
                    Expanded(child: TwoLines(account.name, account.email)),
                  ],
                ),
                InfoRow('Peran', account.role.label),
                const PanelCaption(
                  'Nama dan peran cuma bisa diubah admin utama.',
                ),
              ],
            ),
            const SecurityCard(passwordChanged: 'Terakhir diganti 12 Nov 2026'),
          ],
          side: [
            PanelCard(
              title: 'Perangkat yang masuk',
              spacing: AppSpace.md,
              children: [
                const TwoLines('Laptop ini', 'Jakarta · Aktif sekarang'),
                if (admin.tabletSignedIn) ...[
                  const Divider(),
                  SettingRow(
                    'Tablet',
                    'Jakarta · 26 Des 2026, 17:40',
                    PanelButton.outline(
                      'Keluarkan',
                      onPressed: () {
                        admin.change(() => admin.tabletSignedIn = false);
                        context.toast('Perangkat dikeluarkan');
                      },
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ],
    );
  }
}
