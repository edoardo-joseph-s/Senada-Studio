import 'package:material_ui/material_ui.dart';

import '../admin_shell.dart';
import '../admin_state.dart';
import '../../widgets/switch_row.dart';
import '../../theme/app_theme.dart';
import '../widgets/members.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

const _duties = {
  PanelRole.owner: 'Semua, termasuk rekening',
  PanelRole.reception: 'Check-in, jadwal, lihat booking',
  PanelRole.operator: 'Jadwal dan kondisi alat',
  PanelRole.manager: 'Semua kecuali rekening dan staf',
};

/// Orang yang bisa membuka panel studio.
class StaffPage extends StatelessWidget {
  const StaffPage({super.key});

  @override
  Widget build(BuildContext context) {
    final staff = context.admin.staff;
    final roles = {..._duties}..remove(PanelRole.owner);
    return PanelScaffold(
      title: 'Staf',
      area: PanelArea.staff,
      children: [
        ToolRow(
          start: [
            PanelText(
              '${staff.where((m) => !m.invited).length} orang bisa membuka '
              'panel studio ini',
              muted: true,
            ),
          ],
          end: [
            PanelButton(
              'Undang Staf',
              onPressed: () => inviteMember(
                context,
                title: 'Undang staf',
                emailLabel: 'Email',
                hint: 'nama@email.example',
                roles: roles,
              ),
            ),
          ],
        ),
        PanelTable(
          columns: const [
            PanelColumn('Nama'),
            PanelColumn('Peran', width: 130),
            PanelColumn('Bisa apa saja', width: 240),
            PanelColumn('Status', width: 120),
          ],
          rows: [
            for (final m in staff)
              PanelRow(
                [
                  TwoLines(m.account.name, m.account.email),
                  m.account.role.label,
                  _duties[m.account.role]!,
                  m.invited
                      ? const StatusDot('Diundang', StatusKind.waiting)
                      : const StatusDot('Aktif', StatusKind.success),
                ],
                onTap: () =>
                    manageMember(context, m, roles: roles.keys.toList()),
              ),
          ],
        ),
      ],
    );
  }
}

/// Notifikasi, keamanan, dan akun sendiri di panel studio.
class StudioSettingsPage extends StatelessWidget {
  const StudioSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final account = admin.account!;
    return PanelScaffold(
      title: 'Pengaturan',
      children: [
        TwoColumns(
          main: [
            PanelCard(
              title: 'Kabari saya kalau',
              children: [
                for (final alert in admin.studioAlerts)
                  SettingRow(
                    alert.title,
                    alert.via,
                    AppSwitch(
                      label: alert.title,
                      value: alert.on,
                      onChanged: (on) => admin.change(() => alert.on = on),
                    ),
                  ),
              ],
            ),
            const SecurityCard(passwordChanged: 'Terakhir diganti 3 Nov 2026'),
          ],
          side: [
            PanelCard(
              title: 'Akun',
              spacing: AppSpace.md,
              children: [
                InfoRow('Nama', account.name),
                InfoRow('Email', account.email),
                InfoRow('Peran', account.role.label),
                InfoRow('Studio', admin.studio.name),
                PanelButton.outline(
                  'Keluar',
                  onPressed: () => confirmSignOut(context),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
