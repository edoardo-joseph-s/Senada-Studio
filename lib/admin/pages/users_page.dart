import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
import '../data/panel_partners.dart';
import '../widgets/booking_parts.dart';
import '../widgets/members.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

class UserStatus extends StatelessWidget {
  const UserStatus(this.user, {super.key});

  final PanelUser user;

  @override
  Widget build(BuildContext context) => StatusDot(
    user.status,
    user.blockReason != null ? StatusKind.failed : StatusKind.success,
  );
}

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  static const _all = 'Semua';

  String _tab = _all;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final shown = [
      for (final user in admin.users)
        if ((_tab == _all || user.status == _tab) &&
            '${user.name} ${user.email}'.toLowerCase().contains(
              _query.trim().toLowerCase(),
            ))
          user,
    ];
    return PanelScaffold(
      title: 'Pengguna',
      area: PanelArea.users,
      children: [
        ToolRow(
          start: [
            FilterTabs(
              {
                for (final tab in [_all, 'Aktif', 'Diblokir']) tab: tab,
              },
              selected: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
          ],
          end: [
            CsvButton(
              'pengguna',
              rows: () => [
                ['Nama', 'Email', 'Nomor HP', 'Bergabung', 'Status'],
                for (final user in shown)
                  [
                    user.name,
                    user.email,
                    user.phone,
                    user.joined.dateLabel,
                    user.status,
                  ],
              ],
            ),
          ],
        ),
        ToolRow(
          start: [
            PanelSearch(
              hint: 'Nama atau email',
              onChanged: (text) => setState(() => _query = text),
            ),
          ],
        ),
        if (shown.isEmpty)
          const EmptyPanel(
            icon: 'profile',
            title: 'Pengguna nggak ketemu',
            text: 'Coba ganti kata kunci atau filternya.',
          )
        else
          PanelTable(
            noun: 'pengguna',
            pageSize: 8,
            columns: const [
              PanelColumn('Pengguna'),
              PanelColumn('Nomor HP', width: 140),
              PanelColumn('Bergabung', width: 130),
              PanelColumn('Status', width: 160),
            ],
            rows: [
              for (final user in shown)
                PanelRow([
                  TwoLines(user.name, user.email),
                  user.phone.isEmpty ? '—' : user.phone,
                  user.joined.dateLabel,
                  UserStatus(user),
                ], onTap: () => context.open('/pengguna/${user.email}')),
            ],
          ),
      ],
    );
  }
}

class UserDetailPage extends StatelessWidget {
  const UserDetailPage(this.email, {super.key});

  final String email;

  Future<void> _setBlocked(
    BuildContext context,
    PanelUser user, {
    String? reason,
  }) async {
    final admin = context.admin;
    final saved = await context.attempt(
      () => admin.act(
        'POST',
        '/pengguna/${user.uid}/blokir',
        const {'users'},
        {'blokir': reason != null, 'alasan': ?reason},
      ),
    );
    if (!saved || !context.mounted) return;
    context.toast(
      reason == null
          ? 'Blokir dibuka, pengguna bisa masuk lagi'
          : 'Pengguna diblokir',
    );
  }

  Future<void> _block(BuildContext context, PanelUser user) async {
    const reasons = [
      'Promosi atau spam',
      'Penipuan pembayaran',
      'Merusak alat atau ruangan',
      'Alasan lain',
    ];
    var reason = reasons.first;
    final confirmed = await showPanelDialog(
      context,
      title: 'Blokir pengguna ini?',
      text:
          'Pengguna langsung keluar dan nggak bisa booking. Pemblokiran bisa '
          'dibuka lagi kapan saja.',
      confirm: 'Blokir',
      children: (_, update) => [
        PanelText('${user.name} · ${user.email}', strong: true),
        RadioRows(
          {for (final option in reasons) option: (option, null)},
          label: 'Alasan',
          selected: reason,
          onChanged: (value) {
            reason = value;
            update();
          },
        ),
        const PanelNote(
          'Booking yang masih aktif tetap berlaku. Alasannya ikut tampil di '
          'aplikasi penyewa.',
        ),
      ],
    );
    if (!confirmed || !context.mounted) return;
    await _setBlocked(context, user, reason: reason);
  }

  Future<void> _unblock(BuildContext context, PanelUser user) async {
    final confirmed = await showPanelDialog(
      context,
      title: 'Buka blokir akun ini?',
      text: 'Pengguna bisa masuk dan booking lagi.',
      confirm: 'Buka Blokir',
      width: 460,
      children: (_, _) => [
        PanelText('${user.name} · ${user.email}', strong: true),
      ],
    );
    if (!confirmed || !context.mounted) return;
    await _setBlocked(context, user);
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final user = admin.user(email);
    if (user == null) {
      return PanelScaffold(
        title: 'Pengguna nggak ketemu',
        back: true,
        children: [
          EmptyPanel(
            icon: 'profile',
            title: 'Pengguna nggak ketemu',
            text: 'Cari lagi dari daftar pengguna.',
            actions: [
              PanelButton(
                'Ke Daftar Pengguna',
                onPressed: () => context.goTo('/pengguna'),
              ),
            ],
          ),
        ],
      );
    }
    VoidCallback? edit(VoidCallback action) =>
        context.ifCanEdit(PanelArea.users, action);
    final bookings = admin.bookingsOf(user.uid);
    final review = admin.reviews().where((r) => r.uid == user.uid).firstOrNull;
    final blocked = user.blockReason != null;
    return PanelScaffold(
      title: user.name,
      back: true,
      area: PanelArea.users,
      children: [
        if (blocked)
          PanelAlert(
            'Akun ini lagi diblokir',
            '${user.blockReason}. Diblokir ${user.blockedBy}.',
            action: PanelButton(
              'Buka Blokir',
              onPressed: edit(() => _unblock(context, user)),
            ),
          ),
        TwoColumns(
          main: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.md,
              children: [
                const PanelHeading('Booking'),
                if (bookings.isEmpty)
                  const PanelText('Belum ada booking di sini', muted: true)
                else
                  BookingTable(
                    bookings,
                    columns: const [
                      BookingColumn.code,
                      BookingColumn.studio,
                      BookingColumn.schedule,
                      BookingColumn.total,
                      BookingColumn.status,
                    ],
                  ),
              ],
            ),
            if (review != null)
              PanelCard(
                title: 'Ulasan terakhir',
                spacing: AppSpace.sm,
                children: [
                  PanelText('“${review.text}”'),
                  PanelCaption(
                    'Bintang ${review.stars} · ${review.studio}, '
                    '${review.room} · ${review.date.dateLabel}',
                  ),
                ],
              ),
          ],
          side: [
            PanelCard(
              title: 'Akun',
              trailing: UserStatus(user),
              spacing: AppSpace.md,
              children: [
                InfoRow('Email', user.email),
                InfoRow('Nomor HP', user.phone.isEmpty ? '—' : user.phone),
                InfoRow('Bergabung', user.joined.dateLabel),
              ],
            ),
            PanelCard(
              title: 'Tindakan',
              spacing: AppSpace.md,
              children: [
                PanelButton.outline(
                  'Kirim Tautan Kata Sandi',
                  onPressed: edit(() => sendPasswordLink(context, user.email)),
                ),
                blocked
                    ? PanelButton.outline(
                        'Buka Blokir',
                        onPressed: edit(() => _unblock(context, user)),
                      )
                    : PanelButton.outline(
                        'Blokir Pengguna',
                        onPressed: edit(() => _block(context, user)),
                      ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
