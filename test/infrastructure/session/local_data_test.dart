import 'dart:io';

import 'package:controla_fluxo_3d/infrastructure/session/local_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('RN-M002-03: apaga os temporários e o que foi registrado, mesmo com '
      'uma limpeza que falha', () async {
    final temp = await Directory.systemTemp.createTemp('local_data');
    addTearDown(() => temp.delete(recursive: true));
    File('${temp.path}/a.txt').writeAsStringSync('a');
    Directory('${temp.path}/sub').createSync();

    var cleaned = false;
    final data = LocalData(temporaryDirectory: () async => temp)
      ..register(() async => throw const FileSystemException('x'))
      ..register(() async => cleaned = true);
    await data.clear();

    expect(temp.listSync(), isEmpty);
    expect(cleaned, isTrue);
  });
}
