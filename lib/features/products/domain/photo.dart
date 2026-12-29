import 'dart:typed_data';

/// A lista baixa só a miniatura.
enum PhotoSize { thumb, full }

/// O caminho no bucket, o mesmo do web.
String photoPath(String photoId, PhotoSize size) => '$photoId/${size.name}.jpg';

/// Toda falha sai como `AppError`.
abstract interface class PhotoRepository {
  Future<Uint8List> download(String photoId, PhotoSize size);

  /// A miniatura e a foto inteira.
  Future<void> remove(String photoId);
}
