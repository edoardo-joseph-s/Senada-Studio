import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/photo.dart';

/// Foto besar di atas halaman yang digelapkan.
Future<void> showPhotoViewer(
  BuildContext context,
  List<String> photos, {
  int initial = 0,
}) => showDialog<void>(
  context: context,
  barrierColor: AppColors.overlayPhoto,
  useSafeArea: false,
  builder: (_) => _PhotoViewer(photos, initial: initial),
);

class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer(this.photos, {required this.initial});

  final List<String> photos;
  final int initial;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final _controller = PageController(initialPage: widget.initial);
  late int _index = widget.initial;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      shadowColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(AppSpace.screen),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.md,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_index + 1} / ${widget.photos.length}',
                style: AppText.label.copyWith(color: AppColors.alwaysLight),
              ),
              AppIconButton(
                'close',
                label: 'Tutup',
                circled: true,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          Flexible(
            child: AspectRatio(
              aspectRatio: 350 / 308,
              child: PageView(
                controller: _controller,
                onPageChanged: (index) => setState(() => _index = index),
                children: [
                  for (final photo in widget.photos)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.tag),
                      child: Photo(photo),
                    ),
                ],
              ),
            ),
          ),
          PhotoDots(
            count: widget.photos.length,
            active: _index,
            activeColor: AppColors.alwaysLight,
            color: const Color(0xFF8A8A93),
          ),
        ],
      ),
    );
  }
}

/// Titik penanda foto yang sedang tampil.
class PhotoDots extends StatelessWidget {
  const PhotoDots({
    super.key,
    required this.count,
    required this.active,
    required this.activeColor,
    required this.color,
  });

  final int count;
  final int active;
  final Color activeColor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpace.sm,
        children: [
          for (var i = 0; i < count; i++)
            CircleAvatar(
              radius: 3,
              backgroundColor: i == active ? activeColor : color,
            ),
        ],
      ),
    );
  }
}
