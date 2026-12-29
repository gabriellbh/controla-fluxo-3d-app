import 'dart:typed_data';

/// A lista baixa só a miniatura.
enum PhotoSize { thumb, full }

/// O caminho no bucket, o mesmo do web.
String photoPath(String photoId, PhotoSize size) => '$photoId/${size.name}.jpg';

/// Os dois JPG prontos para envio, sem metadados. [width] e [height] são os de
/// [full].
typedef PreparedPhoto = ({
  Uint8List thumb,
  Uint8List full,
  int width,
  int height,
});

/// O recorte, em décimos de milésimo (0 a 10.000) da imagem já orientada.
typedef PhotoCrop = ({int left, int top, int width, int height});

const cropUnit = 10000;

/// Toda falha sai como `AppError`.
abstract interface class PhotoRepository {
  Future<Uint8List> download(String photoId, PhotoSize size);

  /// A miniatura e a foto inteira.
  Future<void> upload(String photoId, PreparedPhoto photo);

  /// A miniatura e a foto inteira.
  Future<void> remove(String photoId);
}

/// A imagem não pôde ser lida (RN-M010-03).
final class UnreadablePhoto implements Exception {
  const UnreadablePhoto();
}

/// O aplicativo não tem acesso à câmera (RF-M010-09).
final class CameraDenied implements Exception {
  const CameraDenied();
}

enum PhotoOrigin { camera, gallery }

/// Câmera e galeria do aparelho.
abstract interface class PhotoSource {
  /// Os bytes escolhidos; `null` quando a pessoa desiste. Nada fica em disco.
  Future<Uint8List?> pick(PhotoOrigin origin);

  /// Apaga o que sobrou de um aplicativo encerrado com a câmera aberta.
  Future<void> discardLost();
}

/// Orienta, recorta, reduz e grava em JPG.
abstract interface class PhotoCodec {
  /// Lança [UnreadablePhoto].
  Future<PreparedPhoto> prepare(Uint8List bytes, {PhotoCrop? crop});
}

/// O que o formulário pretende fazer com a foto.
sealed class PhotoChange {
  const PhotoChange();
}

final class NoPhoto extends PhotoChange {
  const NoPhoto();

  @override
  bool operator ==(Object other) => other is NoPhoto;

  @override
  int get hashCode => (NoPhoto).hashCode;
}

/// A que o produto já tem.
final class KeptPhoto extends PhotoChange {
  const KeptPhoto(this.photoId);

  final String photoId;

  @override
  bool operator ==(Object other) =>
      other is KeptPhoto && other.photoId == photoId;

  @override
  int get hashCode => photoId.hashCode;
}

/// A do produto copiado, que vai para um arquivo próprio.
final class CopiedPhoto extends PhotoChange {
  const CopiedPhoto(this.sourceId);

  final String sourceId;

  @override
  bool operator ==(Object other) =>
      other is CopiedPhoto && other.sourceId == sourceId;

  @override
  int get hashCode => sourceId.hashCode;
}

final class NewPhoto extends PhotoChange {
  const NewPhoto(this.photo);

  final PreparedPhoto photo;
}
