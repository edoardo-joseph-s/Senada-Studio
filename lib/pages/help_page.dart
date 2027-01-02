import 'package:material_ui/material_ui.dart';

import '../models/dates.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/menu_row.dart';
import '../widgets/overlays.dart';
import '../widgets/switch_row.dart';
import 'navigation.dart';
import 'support_page.dart';

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  int? _open = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final app = context.app;
    final faq = app.faq;
    final chats = app.supportChats ?? const <SupportChat>[];
    return AppPage(
      title: 'Pusat Bantuan',
      padding: AppPage.listPadding,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Pertanyaan Umum',
              style: AppText.subtitle.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpace.xs),
            if (faq == null)
              LoadState(app.errorOf('/konten/faq'), onRetry: app.touch),
            for (final (index, (:question, :answer))
                in (faq ?? const []).indexed) ...[
              if (index > 0) const Divider(),
              _question(context, index, question, answer),
            ],
          ],
        ),
        if (chats.isNotEmpty)
          SettingsGroup('Percakapanmu', bold: true, [
            for (final chat in chats)
              MenuRow(
                icon: 'chat',
                label: chat.topic,
                detail: chat.messages.last.at.dayMonth,
                onTap: () => context.push(SupportChatPage(chat.id)),
              ),
          ]),
        Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.md,
            children: [
              const TitleText(
                'Masih butuh bantuan?',
                'Kirim pertanyaan kamu, tim Senada bakal bantu.',
              ),
              AppButton.outline('Hubungi Kami', onPressed: context.openSupport),
            ],
          ),
        ),
      ],
    );
  }

  Widget _question(
    BuildContext context,
    int index,
    String question,
    String answer,
  ) {
    final colors = context.colors;
    final open = index == _open;
    return Semantics(
      button: true,
      expanded: open,
      child: InkWell(
        onTap: () => setState(() => _open = open ? null : index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.sm,
            children: [
              Row(
                spacing: AppSpace.md,
                children: [
                  Expanded(
                    child: Text(
                      question,
                      style: AppText.label.copyWith(color: colors.textPrimary),
                    ),
                  ),
                  RotatedBox(
                    quarterTurns: open ? 2 : 0,
                    child: AppIcon('chevron_down', color: colors.textPrimary),
                  ),
                ],
              ),
              if (open)
                Text(
                  answer,
                  style: AppText.body.copyWith(color: colors.textSecondary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
