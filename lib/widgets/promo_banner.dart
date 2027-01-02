import 'package:material_ui/material_ui.dart';

import '../data/api.dart';
import '../theme/app_theme.dart';

class PromoBanner extends StatelessWidget {
  const PromoBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.button,
    required this.photo,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final String button;
  final String? photo;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        image: DecorationImage(
          image: photo == null
              ? const AssetImage('assets/images/home/banner_jadwal.jpg')
              : NetworkImage(photoUrl(photo!)) as ImageProvider,
          onError: (_, _) {},
          fit: BoxFit.cover,
          // Foto yang terlalu terang membuat tulisannya susah dibaca.
          colorFilter: const ColorFilter.mode(
            Color(0xFFC2C2C2),
            BlendMode.modulate,
          ),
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
