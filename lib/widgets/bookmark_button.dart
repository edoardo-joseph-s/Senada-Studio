import 'package:material_ui/material_ui.dart';

import '../models/studio.dart';
import '../pages/navigation.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

/// Tombol simpan ke Favorit. [onPhoto] memberi isi putih supaya terbaca di
/// atas foto.
class BookmarkButton extends StatelessWidget {
  const BookmarkButton(this.studio, {super.key, this.onPhoto = false});

  final Studio studio;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    final saved = context.app.saved.contains(studio);
    final color = onPhoto ? AppColors.alwaysDark : context.colors.textPrimary;
    return Semantics(
      button: true,
      toggled: saved,
      label: 'Simpan ${studio.name} ke Favorit',
      child: InkResponse(
        onTap: () => context.toggleSaved(studio),
        radius: 22,
        child: SizedBox.square(
          dimension: 44,
          // Posisi ikon di dalam area sentuh 44px, sesuai design.
          child: Align(
            alignment: onPhoto
                ? const Alignment(0.2, -0.2)
                : const Alignment(1, 0),
            child: Stack(
              children: [
                // Di atas foto: putih artinya belum disimpan, aksen artinya sudah.
                if (onPhoto)
                  AppIcon(
                    'bookmark_filled',
                    color: saved
                        ? context.colors.accent
                        : AppColors.alwaysLight,
                  ),
                AppIcon(
                  saved && !onPhoto ? 'bookmark_filled' : 'bookmark',
                  color: color,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
