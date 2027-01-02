import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'overlays.dart';

/// Tautan percakapan WhatsApp untuk nomor Indonesia, mis. `0812-3456-7890`.
Uri whatsappUri(String phone) => Uri.https(
  'wa.me',
  '/${phone.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp('^0'), '62')}',
);

/// Foto dari galeri atau kamera, dikecilkan supaya muat di batas server.
/// `null` kalau batal atau aksesnya ditolak.
Future<Uint8List?> pickPhoto(
  BuildContext context, {
  bool camera = false,
}) async {
  try {
    final file = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 75,
    );
    return await file?.readAsBytes();
  } on PlatformException {
    if (context.mounted) {
      context.toast('Izinkan akses kamera atau foto dulu', icon: 'info');
    }
    return null;
  }
}

/// Menyimpan isi [RepaintBoundary] berkunci [area] ke galeri.
Future<void> saveToGallery(
  BuildContext context,
  GlobalKey area, {
  required String done,
}) async {
  var message = done;
  try {
    final boundary =
        area.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    await Gal.putImageBytes(png!.buffer.asUint8List());
  } on GalException {
    message = '';
  } on MissingPluginException {
    message = '';
  }
  if (!context.mounted) return;
  message.isEmpty
      ? context.toast('Belum bisa disimpan, screenshot aja', icon: 'info')
      : context.toast(message);
}
