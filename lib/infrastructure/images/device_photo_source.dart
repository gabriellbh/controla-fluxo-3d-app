import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../features/products/domain/photo.dart';

/// Câmera e seletor do sistema. O `image_picker` deixa uma cópia na pasta
/// temporária, apagada assim que os bytes são lidos (CA-M010-15).
final class DevicePhotoSource implements PhotoSource {
  DevicePhotoSource([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick(PhotoOrigin origin) async {
    final XFile? file;
    try {
      file = await _picker.pickImage(
        source: origin == PhotoOrigin.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        requestFullMetadata: false,
      );
    } on PlatformException catch (error) {
      if (error.code.startsWith('camera_access')) throw const CameraDenied();
      throw const UnreadablePhoto();
    }
    if (file == null) return null;
    try {
      return await file.readAsBytes();
    } on IOException {
      throw const UnreadablePhoto();
    } finally {
      await _delete(file.path);
    }
  }

  /// Só o Android encerra o aplicativo com a câmera aberta.
  @override
  Future<void> discardLost() async {
    if (!Platform.isAndroid) return;
    final lost = await _picker.retrieveLostData();
    for (final file in lost.files ?? const <XFile>[]) {
      await _delete(file.path);
    }
  }

  Future<void> _delete(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // Já não existe.
    }
  }
}
