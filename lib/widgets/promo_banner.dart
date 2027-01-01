import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class PromoBanner extends StatelessWidget {
  const PromoBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.button,
    required this.photo,
    required this.onPressed,
    this.dimPhoto = false,
  });

  final String title;
  final String subtitle;
  final String button;
  final String photo;
  final VoidCallback onPressed;

  /// Foto yang terlalu terang digelapkan (exposure -0.4 di design).
  final bool dimPhoto;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        image: DecorationImage(
          image: AssetImage(photo),
          fit: BoxFit.cover,
          colorFilter: dimPhoto
              ? const ColorFilter.mode(Color(0xFFC2C2C2), BlendMode.modulate)
              : null,
        ),
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 171),
        alignment: Alignment.bottomLeft,
        padding: const EdgeInsets.all(AppSpace.lg),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment(1.9, 0),
            colors: [AppColors.overlayPhoto, Color(0x0018181B)],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppText.title.copyWith(color: AppColors.alwaysLight),
            ),
            Text(
              subtitle,
              style: AppText.caption.copyWith(color: AppColors.alwaysLight),
            ),
            const SizedBox(height: AppSpace.md),
            Material(
              color: AppColors.alwaysLight,
              borderRadius: BorderRadius.circular(AppRadius.control),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 9,
                  ),
                  child: Text(
                    button,
                    style: AppText.label.copyWith(color: AppColors.alwaysDark),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
