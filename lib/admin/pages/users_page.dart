import 'package:material_ui/material_ui.dart';

import '../../models/dates.dart';
import '../../theme/app_theme.dart';
import '../../widgets/overlays.dart';
import '../admin_shell.dart';
import '../admin_state.dart';
import '../csv.dart';
import '../data/panel_partners.dart';
import '../widgets/booking_parts.dart';
import '../widgets/panel_dialog.dart';
import '../widgets/panel_parts.dart';
import '../widgets/panel_table.dart';

class UserStatus extends StatelessWidget {
  const UserStatus(this.user, {super.key});

  final PanelUser user;

  @override
  Widget build(BuildContext context) => StatusDot(
    user.status,
    user.blockReason != null
        ? StatusKind.failed
        : user.verified
        ? StatusKind.success
        : StatusKind.waiting,
  );
}

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  static const _all = 'Semua';
  static const _deleted = 'Akun dihapus';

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
    String last(PanelUser user) {
      final dates = admin.bookingsOf(user).map((b) => b.bookedAt).toList()
        ..sort();
      return dates.isEmpty ? '—' : dates.last.dateLabel;
    }

    return PanelScaffold(
      title: 'Pengguna',
      area: PanelArea.users,
      children: [
        ToolRow(
          start: [
            FilterTabs(
              {
                for (final tab in [
                  _all,
                  'Belum verifikasi',
                  'Diblokir',
                  _deleted,
                ])
                  tab: tab,
              },
              selected: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
          ],
          end: [
            if (_tab != _deleted)
              CsvButton(
                'pengguna',
                rows: () => [
                  ['Nama', 'Email', 'Masuk lewat', 'Booking', 'Status'],
                  for (final user in shown)
                    [
                      user.name,
                      user.email,
                      user.via,
                      admin.bookingsOf(user).length,
                      user.status,
                    ],
                ],
              ),
          ],
        ),
        if (_tab == _deleted)
          const _DeletedAccounts()
        else ...[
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
                PanelColumn('Masuk lewat', width: 120),
                PanelColumn('Booking', width: 80, end: true),
                PanelColumn('Terakhir booking', width: 130),
                PanelColumn('Status', width: 160),
              ],
              rows: [
                for (final user in shown)
                  PanelRow([
                    TwoLines(user.name, user.email),
                    user.via,
                    '${admin.bookingsOf(user).length}',
                    last(user),
                    UserStatus(user),
                  ], onTap: () => context.open('/pengguna/${user.email}')),
              ],
            ),
        ],
      ],
    );
  }
}

class _DeletedAccounts extends StatelessWidget {
  const _DeletedAccounts();

  @override
  Widget build(BuildContext context) {
    final total = leaveReasons.values.reduce((a, b) => a + b);
    return TwoColumns(
      main: [
        PanelTable(
          columns: const [
            PanelColumn('Akun', width: 130),
            PanelColumn('Alasan'),
            PanelColumn('Dihapus', width: 120),
            PanelColumn('Data pribadi', width: 150),
          ],
          rows: [
            for (final (account, reason, date, done) in deletedAccounts)
              PanelRow([
                PanelText(account, strong: true),
                reason,
                date,
                done
                    ? const StatusDot('Terhapus', StatusKind.success)
                    : const StatusDot('Sedang dihapus', StatusKind.waiting),
              ]),
          ],
        ),
        const PanelNote(
          'Nama, email, dan nomor HP dihapus. Catatan transaksi tetap '
          'disimpan karena wajib.',
        ),
      ],
      side: [
        PanelCard(
          title: 'Kenapa orang pergi',
          text: '$total akun, Des 2026',
          children: [
            for (final (index, MapEntry(key: reason, value: count))
                in leaveReasons.entries.indexed)
              ProgressRow(
                reason,
                '$count',
                count / (leaveReasons.values.first * 1.2),
                accent: index == 0,
              ),
          ],
        ),
      ],
    );
  }
}

class UserDetailPage extends StatelessWidget {
  const UserDetailPage(this.email, {super.key});

  final String email;

  Future<void> _block(BuildContext context, PanelUser user) async {
    final admin = context.admin;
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
    admin.act('Memblokir pengguna ${user.name}', 'Pengguna', () {
      user
        ..blockReason = reason
        ..blockedBy = '${admin.account!.name}, ${admin.now().dateLabel}';
    });
    context.toast('Pengguna diblokir');
  }

  Future<void> _unblock(BuildContext context, PanelUser user) async {
    final admin = context.admin;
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
    admin.act(
      'Membuka blokir ${user.name}',
      'Pengguna',
      () => user.blockReason = null,
    );
    context.toast('Blokir dibuka, pengguna bisa masuk lagi');
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.admin;
    final user = admin.users.where((u) => u.email == email).firstOrNull;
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
    final bookings = admin.bookingsOf(user);
    final review = admin.reviews
        .where((r) => r.author == user.name)
        .firstOrNull;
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
                const InfoRow('Nomor HP', '0812-xxxx-xxxx'),
                InfoRow('Masuk lewat', user.via),
                InfoRow('Bergabung', user.joined.dateLabel),
                InfoRow('Email terverifikasi', user.verified ? 'Ya' : 'Belum'),
              ],
            ),
            PanelCard(
              title: 'Tindakan',
              spacing: AppSpace.md,
              children: [
                if (!user.verified)
                  PanelButton.outline(
                    'Kirim Ulang Verifikasi',
                    onPressed: edit(() {
                      admin.act(
                        'Mengirim ulang verifikasi ${user.name}',
                        'Pengguna',
                      );
                      context.toast('Email verifikasi dikirim ulang');
                    }),
                  ),
                PanelButton.outline(
                  'Kirim Tautan Kata Sandi',
                  onPressed: edit(() {
                    admin.act(
                      'Mengirim tautan kata sandi ${user.name}',
                      'Pengguna',
                    );
                    context.toast('Tautan kata sandi terkirim');
                  }),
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
