import 'dart:io';

import 'package:controla_fluxo_3d/features/products/domain/photo.dart';
import 'package:controla_fluxo_3d/infrastructure/images/device_photo_source.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

class _MockPicker extends Mock implements ImagePicker {}

void main() {
  late _MockPicker picker;

  setUpAll(() => registerFallbackValue(ImageSource.gallery));
  setUp(() => picker = _MockPicker());

  When<Future<XFile?>> call() => when(
    () => picker.pickImage(
      source: any(named: 'source'),
      requestFullMetadata: false,
    ),
  );

  test('CA-M010-15: o arquivo temporário é apagado depois de lido', () async {
    final directory = await Directory.systemTemp.createTemp();
    addTearDown(() => directory.delete(recursive: true));
    final file = await File('${directory.path}/a.jpg').writeAsBytes([1, 2]);
    call().thenAnswer((_) async => XFile(file.path));

    final bytes = await DevicePhotoSource(picker).pick(PhotoOrigin.gallery);
    expect(bytes, [1, 2]);
    expect(file.existsSync(), isFalse);
  });

  test('desistir devolve nulo', () async {
    call().thenAnswer((_) async => null);
    expect(await DevicePhotoSource(picker).pick(PhotoOrigin.camera), isNull);
  });

  test('RF-M010-09: câmera negada é reconhecida', () async {
    call().thenThrow(PlatformException(code: 'camera_access_denied'));
    await expectLater(
      DevicePhotoSource(picker).pick(PhotoOrigin.camera),
      throwsA(isA<CameraDenied>()),
    );
  });
}
