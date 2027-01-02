import 'package:material_ui/material_ui.dart';

import '../data/api.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';
import 'app_icon.dart';
import 'app_page.dart';

bool _busy = false;

extension OverlayContext on BuildContext {
  Future<T?> push<T>(Widget page) =>
      Navigator.of(this).push<T>(MaterialPageRoute(builder: (_) => page));

  void replace(Widget page) =>
      Navigator.of(this)
          .pushReplacement(MaterialPageRoute<void>(builder: (_) => page));

  void toast(
    String text, {
    String icon = 'check',
    String? action,
    VoidCallback? onAction,
  }) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          content: Row(
            spacing: AppSpace.sm,
            children: [
              AppIcon(icon, color: AppColors.alwaysLight, size: 20),
              Expanded(
                child: Text(
                  text,
                  style: AppText.label.copyWith(color: AppColors.alwaysLight),
                ),
              ),
            ],
          ),
          action: action == null
              ? null
              : SnackBarAction(
                  label: action,
                  textColor: AppColors.alwaysLight,
                  onPressed: onAction!,
                ),
          persist: false,
        ),
      );
  }

  /// Menjalankan permintaan ke server. Kesalahannya tampil sebagai pesan, dan
  /// ketukan berikutnya diabaikan selama yang pertama belum selesai.
  Future<bool> attempt(Future<void> Function() action) async {
    if (_busy) return false;
    _busy = true;
    try {
      await action();
      return true;
    } on ApiError catch (error) {
      if (mounted) toast(error.message, icon: 'info');
      return false;
    } finally {
      _busy = false;
    }
  }

  /// Pengganti navigasi sampai halaman tujuannya dibuat.
  void comingSoon(String page) =>
      toast('Halaman $page belum tersedia', icon: 'info');
}

/// Dialog tengah layar. Mengembalikan `true` kalau tombol utama ditekan.
Future<bool> showAppDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  String? cancel,
  Widget? content,
  Widget? leading,
  bool dismissible = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: dismissible,
    barrierColor: context.colors.overlay,
    builder: (context) {
      final colors = context.colors;
      final confirmButton = AppButton(
        confirm,
        padding: AppSpace.sm,
        onPressed: () => Navigator.pop(context, true),
      );
      return Dialog(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(AppSpace.screen),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 350),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.screen,
              children: [
                if (leading != null) Center(child: leading),
                MessageText(title: title, message: message),
                ?content,
                if (cancel == null)
                  confirmButton
                else
                  ButtonPair(
                    AppButton.outline(
                      cancel,
                      padding: AppSpace.sm,
                      onPressed: () => Navigator.pop(context, false),
                    ),
                    confirmButton,
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Lembar dari bawah layar dengan judul dan tombol tutup.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required String title,
  required Widget child,
  Widget? bottom,
  bool largeTitle = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.colors.background,
    barrierColor: context.colors.overlay,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet),
      ),
    ),
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.md,
            AppSpace.md,
            largeTitle ? AppSpace.xs : 0,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: (largeTitle ? AppText.title : AppText.subtitle)
                      .copyWith(color: context.colors.textPrimary),
                ),
              ),
              AppIconButton(
                'close',
                label: 'Tutup',
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpace.screen,
              AppSpace.sm,
              AppSpace.screen,
              AppSpace.xl +
                  MediaQuery.viewInsetsOf(context).bottom +
                  (bottom == null ? MediaQuery.paddingOf(context).bottom : 0),
            ),
            child: child,
          ),
        ),
        if (bottom != null) BottomBar(child: bottom),
      ],
    ),
  );
}

/// Judul dan penjelasan rata tengah.
class MessageText extends StatelessWidget {
  const MessageText({
    super.key,
    required this.title,
    required this.message,
    this.small = false,
  });

  final String title;
  final String message;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      spacing: small ? AppSpace.xs : AppSpace.sm,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppText.title.copyWith(color: colors.textPrimary),
        ),
        Text(
          message,
          textAlign: TextAlign.center,
          style: (small ? AppText.caption : AppText.body).copyWith(
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Isi halaman yang kosong, gagal dimuat, atau butuh login.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final String icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        Center(
          child: CircleAvatar(
            radius: 36,
            backgroundColor: colors.surface,
            child: AppIcon(icon, color: colors.textPrimary),
          ),
        ),
        MessageText(title: title, message: message),
        if (action != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.sm),
            child: AppButton(action!, onPressed: onAction),
          ),
      ],
    );
  }
}

/// Pengganti isi yang belum ada: lingkaran berputar selama dimuat, atau pesan
/// dengan tombol Coba Lagi kalau gagal.
class LoadState extends StatelessWidget {
  const LoadState(this.error, {super.key, required this.onRetry});

  final ApiError? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => error == null
      ? Center(
          child: CircularProgressIndicator(
            color: context.colors.accent,
            semanticsLabel: 'Memuat',
          ),
        )
      : EmptyState(
          icon: 'warning',
          title: 'Belum bisa dimuat',
          message: error!.message,
          action: 'Coba Lagi',
          onAction: onRetry,
        );
}

/// [EmptyState] di tengah sisa layar, sedikit naik supaya terlihat pas.
class SliverEmpty extends StatelessWidget {
  const SliverEmpty(this.state, {super.key});

  final Widget state;

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          0,
          AppSpace.screen,
          2 * AppSpace.xxl + AppSpace.xl,
        ),
        child: Center(child: state),
      ),
    );
  }
}
