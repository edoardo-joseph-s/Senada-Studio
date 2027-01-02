import 'package:material_ui/material_ui.dart';

import '../data/api.dart';
import '../theme/app_theme.dart';
import 'app_icon.dart';

/// Foto dari server. Yang belum ada atau gagal dimuat diganti kotak abu-abu.
class Photo extends StatelessWidget {
  const Photo(this.path, {super.key, this.width, this.height, this.headers});

  final String? path;
  final double? width;
  final double? height;

  /// Login, untuk foto yang tidak boleh dibuka umum.
  final Map<String, String>? headers;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final blank = Container(
      width: width,
      height: height,
      color: colors.surface,
      alignment: Alignment.center,
      child: AppIcon('image', color: colors.textMuted),
    );
    return path == null
        ? blank
        : Image.network(
            photoUrl(path!),
            headers: headers,
            width: width,
            height: height,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => blank,
          );
  }
}
