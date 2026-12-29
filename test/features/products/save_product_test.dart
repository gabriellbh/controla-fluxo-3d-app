import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/products/domain/photo.dart';
import 'package:controla_fluxo_3d/features/products/domain/photo_cache.dart';
import 'package:controla_fluxo_3d/features/products/domain/save_product.dart';
import 'package:flutter_test/flutter_test.dart';

import 'products_fakes.dart';

void main() {
  late FakePhotos photos;
  late SaveProduct save;
  late List<String?> saved;
  final PreparedPhoto photo = (
    thumb: onePixel,
    full: onePixel,
    width: 1,
    height: 1,
  );

  setUp(() {
    photos = FakePhotos();
    save = SaveProduct(photos, PhotoCache(photos), newId: () => 'new');
    saved = [];
  });

  Future<String> write(String? photoId) async {
    saved.add(photoId);
    return 'p1';
  }

  Future<String> refuse(AppErrorCode code) => save(
    NewPhoto(photo),
    previous: 'old',
    save: (_) async => throw AppError(code),
  );

  Matcher fails(AppErrorCode code) =>
      throwsA(isA<AppError>().having((e) => e.code, 'code', code));

  test('RF-M010-08: envia, grava e só depois apaga a antiga', () async {
    await save(NewPhoto(photo), previous: 'old', save: write);
    expect(photos.uploaded.keys, ['new']);
    expect(saved, ['new']);
    expect(photos.removed, ['old']);
  });

  test('RF-M010-08: manter não envia nem apaga; remover apaga', () async {
    await save(const KeptPhoto('old'), previous: 'old', save: write);
    expect(photos.removed, isEmpty);
    await save(const NoPhoto(), previous: 'old', save: write);
    expect(saved, ['old', null]);
    expect(photos.uploaded, isEmpty);
    expect(photos.removed, ['old']);
  });

  test('CA-M010-12: a cópia envia um arquivo próprio', () async {
    await save(const CopiedPhoto('original'), save: write);
    expect(photos.uploaded.keys, ['new']);
    expect(saved, ['new']);
    expect(photos.removed, isEmpty);
  });

  for (final code in [AppErrorCode.unavailable, AppErrorCode.unknownResult]) {
    test('CA-M010-03: ${code.name} no envio não grava o produto', () async {
      photos.failUpload = AppError(code);
      await expectLater(
        save(NewPhoto(photo), previous: 'old', save: write),
        fails(AppErrorCode.photoUpload),
      );
      expect(saved, isEmpty);
      expect(photos.removed, ['new']);
    });
  }

  test(
    'RN-M010-05: gravação recusada apaga a nova e mantém a antiga',
    () async {
      await expectLater(
        refuse(AppErrorCode.duplicate),
        fails(AppErrorCode.duplicate),
      );
      expect(photos.removed, ['new']);
    },
  );

  test('RN-M010-05: sem resposta da gravação, nada é apagado', () async {
    await expectLater(
      refuse(AppErrorCode.unknownResult),
      fails(AppErrorCode.unknownResult),
    );
    expect(photos.removed, isEmpty);
  });

  test('RN-M010-05: falha ao apagar a antiga não é avisada', () async {
    photos.failing.add('old');
    expect(await save(NewPhoto(photo), previous: 'old', save: write), 'p1');
  });

  test('o id gerado é um UUID v4 em minúsculas', () async {
    final real = SaveProduct(photos, PhotoCache(photos));
    await real(NewPhoto(photo), save: write);
    expect(
      saved.single,
      matches(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-'
        r'[0-9a-f]{12}$',
      ),
    );
  });
}
