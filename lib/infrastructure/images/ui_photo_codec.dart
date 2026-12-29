import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

import '../../features/products/domain/photo.dart';

const _fullSide = 1200;
const _thumbSide = 160;
const _quality = 85;

/// Teto da leitura com recorte, para a memória não crescer sem limite.
const _maxDecodeSide = 4096;

/// Lê com o decodificador do sistema, que aplica a orientação e abre HEIC onde
/// o aparelho abre; desenha sobre branco; e grava o JPG a partir dos pixels, sem
/// metadados (DA19).
final class UiPhotoCodec implements PhotoCodec {
  @override
  Future<PreparedPhoto> prepare(Uint8List bytes, {PhotoCrop? crop}) async {
    try {
      final image = await _decode(bytes, crop);
      try {
        final source = _sourceOf(image, crop);
        final full = await _draw(image, source, _fullSide);
        final thumb = await _draw(image, source, _thumbSide);
        return (
          full: full.bytes,
          thumb: thumb.bytes,
          width: full.width,
          height: full.height,
        );
      } finally {
        image.dispose();
      }
    } on Exception {
      throw const UnreadablePhoto();
    }
  }

  /// Já reduzida, para 12 MP não ocupar a memória inteira.
  Future<ui.Image> _decode(Uint8List bytes, PhotoCrop? crop) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    // O recorte aproveita só uma parte: lê maior para ela não perder nitidez.
    final part = crop == null ? cropUnit : max(1, min(crop.width, crop.height));
    final wanted = min(_maxDecodeSide, _fullSide * cropUnit ~/ part);
    final wide = descriptor.width >= descriptor.height;
    final longer = wide ? descriptor.width : descriptor.height;
    final codec = await descriptor.instantiateCodec(
      targetWidth: wide && longer > wanted ? wanted : null,
      targetHeight: !wide && longer > wanted ? wanted : null,
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
      descriptor.dispose();
      buffer.dispose();
    }
  }

  ui.Rect _sourceOf(ui.Image image, PhotoCrop? crop) {
    if (crop == null) {
      return ui.Rect.fromLTWH(
        0,
        0,
        image.width.toDouble(),
        image.height.toDouble(),
      );
    }
    return ui.Rect.fromLTWH(
      image.width * crop.left / cropUnit,
      image.height * crop.top / cropUnit,
      image.width * crop.width / cropUnit,
      image.height * crop.height / cropUnit,
    );
  }

  /// Nunca amplia.
  Future<({Uint8List bytes, int width, int height})> _draw(
    ui.Image image,
    ui.Rect source,
    int side,
  ) async {
    final scale = min(1, side / max(source.width, source.height));
    final width = max(1, (source.width * scale).round());
    final height = max(1, (source.height * scale).round());
    final target = ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder)
      ..drawRect(target, ui.Paint()..color = const ui.Color(0xFFFFFFFF))
      ..drawImageRect(
        image,
        source,
        target,
        ui.Paint()..filterQuality = ui.FilterQuality.high,
      );
    final picture = recorder.endRecording();
    final drawn = await picture.toImage(width, height);
    picture.dispose();
    final data = await drawn.toByteData();
    drawn.dispose();
    if (data == null) throw const UnreadablePhoto();
    final pixels = data.buffer.asUint8List();
    final jpg = await Isolate.run(() => _encode(pixels, width, height));
    return (bytes: jpg, width: width, height: height);
  }
}

Uint8List _encode(Uint8List rgba, int width, int height) => img.encodeJpg(
  img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    bytesOffset: rgba.offsetInBytes,
    numChannels: 4,
  ),
  quality: _quality,
);
