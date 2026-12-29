// Storage de fotos contra o Supabase local. Rodar: flutter test --tags contract
@Tags(['contract'])
library;

import 'dart:math';
import 'dart:typed_data';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/products/data/photo_repository_impl.dart';
import 'package:controla_fluxo_3d/features/products/domain/photo.dart';
import 'package:controla_fluxo_3d/infrastructure/supabase/supabase_errors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'contract_client.dart';

/// Um UUID v4 minúsculo, como os das fotos.
String _uuid() {
  final random = Random();
  String hex(int length) =>
      [for (var i = 0; i < length; i++) random.nextInt(16).toRadixString(16)]
          .join();
  return '${hex(8)}-${hex(4)}-4${hex(3)}-a${hex(3)}-${hex(12)}';
}

void main() {
  late SupabaseClient client;
  late PhotoRepository repository;
  final id = _uuid();
  final jpg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);

  setUpAll(() async {
    client = await contractClient();
    repository = PhotoRepositoryImpl(client, SessionSignals());
  });

  tearDownAll(
    () => client.storage.from(photoBucket).remove([
      photoPath(id, PhotoSize.thumb),
      photoPath(id, PhotoSize.full),
    ]),
  );

  Future<void> upload(
    String path,
    Uint8List bytes, {
    String type = 'image/jpeg',
  }) async {
    try {
      await client.storage
          .from(photoBucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: type),
          );
    } on Object catch (cause) {
      throw mapSupabaseError(cause, op: Operation.write);
    }
  }

  Matcher fails(AppErrorCode code) =>
      throwsA(isA<AppError>().having((error) => error.code, 'code', code));

  test('RF-M010-08: envia a miniatura e a foto, e remove as duas', () async {
    final sent = _uuid();
    await repository.upload(sent, (thumb: jpg, full: jpg, width: 1, height: 1));
    expect(await repository.download(sent, PhotoSize.thumb), jpg);
    expect(await repository.download(sent, PhotoSize.full), jpg);
    await repository.remove(sent);
  });

  test('PM5: baixa o que foi enviado', () async {
    final path = photoPath(id, PhotoSize.thumb);
    await upload(path, jpg);
    expect(await repository.download(id, PhotoSize.thumb), jpg);
  });

  test('RF-M010-05: remove apaga as duas, e repetir não falha', () async {
    final other = _uuid();
    await upload(photoPath(other, PhotoSize.thumb), jpg);
    await repository.remove(other);
    await repository.remove(other);
    await expectLater(
      repository.download(other, PhotoSize.thumb),
      fails(AppErrorCode.notFound),
    );
  });

  test('PM5: foto que não existe é notFound', () async {
    await expectLater(
      repository.download(_uuid(), PhotoSize.full),
      fails(AppErrorCode.notFound),
    );
  });

  test('PM5: caminho repetido é duplicate', () async {
    await expectLater(
      upload(photoPath(id, PhotoSize.thumb), jpg),
      fails(AppErrorCode.duplicate),
    );
  });

  test('PM5: mais de 2 MB é fileTooLarge', () async {
    await expectLater(
      upload(photoPath(id, PhotoSize.full), Uint8List(2 * 1024 * 1024 + 1)),
      fails(AppErrorCode.fileTooLarge),
    );
  });

  test('PM5: outro tipo é invalidFileType', () async {
    await expectLater(
      upload(photoPath(id, PhotoSize.full), jpg, type: 'image/png'),
      fails(AppErrorCode.invalidFileType),
    );
  });
}
