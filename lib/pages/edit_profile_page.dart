import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/app_button.dart';
import '../widgets/app_page.dart';
import '../widgets/app_text_field.dart';
import '../widgets/menu_row.dart';
import '../widgets/overlays.dart';
import 'profile_page.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  TextEditingController? _name;
  TextEditingController? _phone;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _name ??= TextEditingController(text: context.app.name);
    _phone ??= TextEditingController(text: context.app.phone);
  }

  @override
  void dispose() {
    _name?.dispose();
    _phone?.dispose();
    super.dispose();
  }

  bool get _phoneValid {
    final text = _phone!.text.trim();
    final digits = text.replaceAll(RegExp(r'\D'), '').length;
    return RegExp(r'^\+?[\d\- ]+$').hasMatch(text) &&
        digits >= 9 &&
        digits <= 15;
  }

  void _save() {
    context.app.updateProfile(
      name: _name!.text.trim(),
      phone: _phone!.text.trim(),
    );
    Navigator.pop(context);
    context.toast('Profil diperbarui');
  }

  /// shortcut: memakai foto contoh, tambah image_picker untuk foto asli.
  Future<void> _changePhoto() async {
    final choice = await showAppSheet<String>(
      context,
      title: 'Ubah foto profil',
      child: Builder(
        builder: (context) => Column(
          children: [
            for (final (icon, label) in const [
              ('camera', 'Ambil foto'),
              ('image', 'Pilih dari galeri'),
              ('close', 'Hapus foto'),
            ])
              MenuRow(
                icon: icon,
                label: label,
                showArrow: false,
                onTap: () => Navigator.pop(context, label),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'Hapus foto') {
      context.app.setPhoto(null);
    } else {
      context.app.setPhoto('assets/images/home/melodi_hub.jpg');
      context.toast('Foto profil diperbarui');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final valid = _name!.text.trim().isNotEmpty && _phoneValid;
    return AppPage(
      title: 'Edit Profil',
      padding: AppPage.listPadding,
      bottom: AppButton('Simpan Perubahan', onPressed: valid ? _save : null),
      children: [
        Column(
          spacing: AppSpace.xs,
          children: [
            ProfileAvatar(photo: app.photo, size: 96),
            AppButton(
              'Ubah Foto',
              icon: 'camera',
              style: AppButtonStyle.text,
              onPressed: _changePhoto,
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.lg,
          children: [
            AppTextField(
              label: 'Nama Lengkap',
              hint: 'Ketik nama kamu',
              icon: 'profile',
              controller: _name,
              maxLength: 60,
              onChanged: (_) => setState(() {}),
            ),
            AppTextField(
              label: 'Email',
              hint: '',
              value: app.email,
              icon: 'email',
              onTap: () => context.comingSoon('Ganti Email'),
            ),
            AppTextField(
              label: 'Nomor HP',
              hint: 'Ketik nomor HP',
              icon: 'mobile',
              controller: _phone,
              maxLength: 20,
              keyboardType: TextInputType.phone,
              help: _phoneValid ? null : 'Nomor HP harus 9–15 angka.',
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ],
    );
  }
}
