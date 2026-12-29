import 'dart:typed_data';

import 'package:controla_fluxo_3d/features/products/domain/photo.dart';
import 'package:controla_fluxo_3d/infrastructure/images/ui_photo_codec.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final codec = UiPhotoCodec();

  img.Image solid(int width, int height, img.Color color, {int channels = 3}) =>
      img.fill(
        img.Image(width: width, height: height, numChannels: channels),
        color: color,
      );

  img.Image read(Uint8List bytes) => img.decodeJpg(bytes)!;

  test('RN-M010-03: PNG transparente vira JPG com fundo branco', () async {
    final png = img.encodePng(
      solid(40, 30, img.ColorRgba8(0, 0, 0, 0), channels: 4),
    );
    final photo = await codec.prepare(png);
    final pixel = read(photo.full).getPixel(20, 15);
    expect([pixel.r, pixel.g, pixel.b], everyElement(greaterThan(250)));
  });

  test('RN-M010-02: reduz a 1.200 e 160 px, sem ampliar', () async {
    final big = await codec.prepare(
      img.encodePng(solid(2400, 600, img.ColorRgb8(10, 20, 30))),
    );
    expect((big.width, big.height), (1200, 300));
    expect(read(big.thumb).width, 160);

    final small = await codec.prepare(
      img.encodePng(solid(80, 60, img.ColorRgb8(10, 20, 30))),
    );
    expect((small.width, small.height), (80, 60));
    expect(read(small.thumb).width, 80);
  });

  test('RN-M010-06: aplica a orientação e não leva metadados', () async {
    final source = solid(200, 100, img.ColorRgb8(10, 20, 30));
    source.exif.imageIfd.orientation = 6;
    source.exif.gpsIfd['GPSLatitudeRef'] = 'S';
    final jpg = img.encodeJpg(source);
    expect(read(jpg).exif.isEmpty, isFalse, reason: 'a origem tem EXIF');

    final photo = await codec.prepare(jpg);
    expect((photo.width, photo.height), (100, 200));
    for (final bytes in [photo.full, photo.thumb]) {
      expect(img.decodeJpgExif(bytes)?.isEmpty ?? true, isTrue);
    }
  });

  test('RF-M010-08: o recorte usa só a parte escolhida', () async {
    final source = solid(400, 200, img.ColorRgb8(255, 0, 0));
    img.fillRect(
      source,
      x1: 200,
      y1: 0,
      x2: 399,
      y2: 199,
      color: img.ColorRgb8(0, 0, 255),
    );
    final photo = await codec.prepare(
      img.encodePng(source),
      crop: (left: 5000, top: 0, width: 5000, height: 10000),
    );
    expect((photo.width, photo.height), (200, 200));
    final pixel = read(photo.full).getPixel(100, 100);
    expect(pixel.b, greaterThan(240));
    expect(pixel.r, lessThan(15));
  });

  test('RN-M010-03: o que não é imagem é recusado', () async {
    await expectLater(
      codec.prepare(Uint8List.fromList([1, 2, 3])),
      throwsA(isA<UnreadablePhoto>()),
    );
  });
}
