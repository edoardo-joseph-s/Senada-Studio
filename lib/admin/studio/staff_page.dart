import 'package:material_ui/material_ui.dart';

import '../admin_shell.dart';
import '../admin_state.dart';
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
    final staff = context.admin.members;
    final roles = {..._duties}..remove(PanelRole.owner);
    return PanelScaffold(
      title: 'Staf',
      area: PanelArea.staff,
      children: [
        ToolRow(
          start: [
            PanelText(
              '${staff.length} orang bisa membuka '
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
            PanelColumn('Email'),
            PanelColumn('Peran', width: 130),
            PanelColumn('Bisa apa saja', width: 240),
          ],
          rows: [
            for (final m in staff)
              PanelRow(
                [
                  PanelText(m.email, strong: true),
                  m.role.label,
                  _duties[m.role]!,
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

/// Keamanan dan akun sendiri di panel studio.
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
          main: const [SecurityCard()],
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
