import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_icon.dart';

/// Tombol simpan ke Favorit. [onPhoto] memberi isi putih supaya terbaca di
/// atas foto.
class BookmarkButton extends StatelessWidget {
  const BookmarkButton({
    super.key,
    required this.saved,
    required this.onPressed,
    required this.studioName,
    this.onPhoto = false,
  });

  final bool saved;
  final VoidCallback onPressed;
  final String studioName;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    final color = onPhoto ? AppColors.alwaysDark : context.colors.textPrimary;
    return Semantics(
      button: true,
      toggled: saved,
      label: 'Simpan $studioName ke Favorit',
      child: InkResponse(
        onTap: onPressed,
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
                if (onPhoto && !saved)
                  const AppIcon(
                    'bookmark_filled',
                    color: AppColors.alwaysLight,
                  ),
                AppIcon(saved ? 'bookmark_filled' : 'bookmark', color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
