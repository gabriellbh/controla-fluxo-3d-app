import 'dart:math';

import '../../../core/errors/app_error.dart';
import 'photo.dart';
import 'photo_cache.dart';

/// Envia a foto, grava o produto e apaga a antiga, nessa ordem (RN-M010-05).
final class SaveProduct {
  SaveProduct(this._photos, this._cache, {String Function()? newId})
    : _newId = newId ?? _uuid;

  final PhotoRepository _photos;
  final PhotoCache _cache;
  final String Function() _newId;

  /// [previous] é a foto que o produto tem hoje; [save] grava com o `photo_id`
  /// final e devolve o `id` do produto.
  Future<String> call(
    PhotoChange change, {
    required Future<String> Function(String? photoId) save,
    String? previous,
  }) async {
    final (photoId, uploaded) = switch (change) {
      NoPhoto() => (null, false),
      KeptPhoto(:final photoId) => (photoId, false),
      NewPhoto() || CopiedPhoto() => (await _upload(change), true),
    };
    final String id;
    try {
      id = await save(photoId);
    } on AppError catch (error) {
      // Sem resposta, o banco pode ter gravado: nada é apagado.
      if (uploaded && error.code != AppErrorCode.unknownResult) {
        await _cache.delete(photoId!);
      }
      rethrow;
    }
    if (previous != null && previous != photoId) await _cache.delete(previous);
    return id;
  }

  Future<String> _upload(PhotoChange change) async {
    final id = _newId();
    try {
      final photo = switch (change) {
        NewPhoto(:final photo) => photo,
        CopiedPhoto(:final sourceId) => (
          thumb: await _cache.get(sourceId, PhotoSize.thumb),
          full: await _cache.get(sourceId, PhotoSize.full),
          // Só o envio os usa, e não precisa das medidas.
          width: 0,
          height: 0,
        ),
        _ => throw StateError('Sem foto para enviar.'),
      };
      await _photos.upload(id, photo);
      return id;
    } on AppError catch (error) {
      await _cache.delete(id);
      if (error.code == AppErrorCode.sessionExpired) rethrow;
      throw AppError(AppErrorCode.photoUpload, error);
    }
  }
}

/// UUID v4 em minúsculas.
String _uuid() {
  final random = Random.secure();
  final bytes = [for (var i = 0; i < 16; i++) random.nextInt(256)];
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = [for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0')]
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
