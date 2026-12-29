import 'dart:typed_data';

import '../../../core/errors/app_error.dart';
import 'photo.dart';

/// As fotos da conta, só em memória (RN-M010-04). Passado o limite, sai a
/// usada há mais tempo; cada foto é pedida uma vez.
final class PhotoCache {
  PhotoCache(this._photos, {this.maxBytes = 30 * 1024 * 1024});

  final PhotoRepository _photos;
  final int maxBytes;

  /// Na ordem de uso: a primeira é a mais antiga.
  final _bytes = <String, Uint8List>{};
  final _pending = <String, Future<Uint8List>>{};
  int _size = 0;

  /// Muda a cada limpeza: o que foi pedido antes não é guardado.
  int _generation = 0;

  int get size => _size;

  /// Sem pedir nada.
  Uint8List? peek(String photoId, PhotoSize size) =>
      _bytes[photoPath(photoId, size)];

  Future<Uint8List> get(String photoId, PhotoSize size) {
    final key = photoPath(photoId, size);
    final kept = _bytes.remove(key);
    if (kept != null) {
      _bytes[key] = kept;
      return Future.value(kept);
    }
    return _pending[key] ??= _download(key, photoId, size);
  }

  /// A falha não é guardada: o próximo pedido tenta de novo.
  Future<Uint8List> _download(
    String key,
    String photoId,
    PhotoSize size,
  ) async {
    final generation = _generation;
    try {
      final bytes = await _photos.download(photoId, size);
      if (generation == _generation) _keep(key, bytes);
      return bytes;
    } finally {
      if (generation == _generation) _pending.remove(key)?.ignore();
    }
  }

  /// Apaga o arquivo de um produto excluído. A falha não é avisada: sobra um
  /// arquivo sem uso.
  Future<void> delete(String photoId) async {
    for (final size in PhotoSize.values) {
      _size -= _bytes.remove(photoPath(photoId, size))?.length ?? 0;
    }
    try {
      await _photos.remove(photoId);
    } on AppError {
      // Sem efeito nos dados.
    }
  }

  void _keep(String key, Uint8List bytes) {
    if (bytes.length > maxBytes) return;
    _bytes[key] = bytes;
    _size += bytes.length;
    while (_size > maxBytes) {
      _size -= _bytes.remove(_bytes.keys.first)!.length;
    }
  }

  void clear() {
    _generation++;
    _bytes.clear();
    _pending.clear();
    _size = 0;
  }
}
