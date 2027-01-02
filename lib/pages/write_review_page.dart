import 'package:material_ui/material_ui.dart';

import '../models/order.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_icon.dart';
import '../widgets/app_page.dart';
import '../widgets/app_text_field.dart';
import '../widgets/device.dart';
import '../widgets/overlays.dart';
import '../widgets/result_page.dart';
import '../widgets/review_card.dart';
import 'orders_page.dart';

class WriteReviewPage extends StatefulWidget {
  const WriteReviewPage(this.order, {super.key});

  final Order order;

  @override
  State<WriteReviewPage> createState() => _WriteReviewPageState();
}

class _WriteReviewPageState extends State<WriteReviewPage> {
  static const _maxPhotos = 3;

  final _text = TextEditingController();
  final _photos = <String>[];
  int _stars = 0;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final bytes = await pickPhoto(context);
    if (bytes == null || !mounted) return;
    await context.attempt(() async {
      final url = await context.app.uploadPhoto(bytes);
      if (mounted) setState(() => _photos.add(url));
    });
  }

  Future<void> _submit() async {
    final sent = await context.attempt(
      () => context.app.addReview(
        widget.order,
        stars: _stars,
        text: _text.text.trim(),
        photos: _photos,
      ),
    );
    if (!sent || !mounted) return;
    await showAppDialog(
      context,
      leading: const ResultIcon('check'),
      title: 'Ulasan terkirim',
      message: 'Makasih, ulasan kamu bantu musisi lain pilih studio.',
      confirm: 'Selesai',
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final caption = AppText.caption.copyWith(color: colors.textSecondary);
    return AppPage(
      title: 'Tulis Ulasan',
      bottom: AppButton(
        'Kirim Ulasan',
        onPressed: _stars == 0 ? null : _submit,
      ),
      children: [
        AppCard(child: SessionInfo(widget.order, spacing: AppSpace.xs)),
        Column(
          spacing: AppSpace.sm,
          children: [
            Text(
              'Gimana pengalaman kamu?',
              textAlign: TextAlign.center,
              style: AppText.title.copyWith(color: colors.textPrimary),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpace.xs,
              children: [
                for (var star = 1; star <= 5; star++)
                  Semantics(
                    button: true,
                    selected: star == _stars,
                    label: '$star bintang',
                    child: InkResponse(
                      radius: 24,
                      onTap: () => setState(() => _stars = star),
                      child: AppIcon(
                        star <= _stars ? 'star' : 'star_outline',
                        size: 44,
                        color: star <= _stars
                            ? colors.accent
                            : colors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
            Text('Pencet bintang buat kasih nilai', style: caption),
          ],
        ),
        AppTextField(
          label: 'Ulasan kamu',
          optional: true,
          filled: false,
          hint: 'Ceritain soal ruangan, alat, atau pelayanannya.',
          controller: _text,
          lines: 4,
          maxLength: 500,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.sm,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.sm,
              children: [
                Text(
                  'Tambah foto',
                  style: AppText.subtitle.copyWith(color: colors.textPrimary),
                ),
                Text('Opsional, maksimal $_maxPhotos', style: caption),
              ],
            ),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                for (final photo in _photos)
                  Semantics(
                    button: true,
                    label: 'Hapus foto',
                    child: InkWell(
                      onTap: () => setState(() => _photos.remove(photo)),
                      child: PhotoThumb(photo, size: 72),
                    ),
                  ),
                if (_photos.length < _maxPhotos)
                  Semantics(
                    button: true,
                    label: 'Tambah foto',
                    child: InkWell(
                      onTap: _addPhoto,
                      child: Container(
                        width: 72,
                        height: 72,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border.all(color: colors.borderStrong),
                          borderRadius: BorderRadius.circular(AppRadius.tag),
                        ),
                        child: AppIcon('plus', color: colors.textPrimary),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
