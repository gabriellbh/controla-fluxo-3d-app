// Imagens de referência do layout. As fontes são rasterizadas de modo
// diferente em cada sistema: valem no macOS e ficam fora do GitHub Actions.
// Atualizar, depois de aprovado: flutter test --update-goldens --tags golden
@Tags(['golden'])
library;

import 'dart:io';

import 'package:controla_fluxo_3d/app/theme/app_theme.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/connection/presentation/invalid_config_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'connection_fakes.dart';

Future<void> _loadFonts() async {
  final dir =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        Future.value(
          ByteData.sublistView(File('$dir/$file').readAsBytesSync()),
        ),
      );
    }
    return loader.load();
  }

  await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
  await (FontLoader('packages/lucide_icons_flutter/Lucide')..addFont(
        rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
      ))
      .load();
}

void main() {
  setUpAll(_loadFonts);

  final screens = <String, Widget Function()>{
    'verificando': () => connectionPage(FakeConnectionRepository()),
    'conectado': () => connectionPage(FakeConnectionRepository([null])),
    'banco_fora_do_ar': () =>
        connectionPage(FakeConnectionRepository([AppErrorCode.unavailable])),
    'banco_desatualizado': () => connectionPage(
      FakeConnectionRepository([AppErrorCode.outdatedDatabase]),
    ),
    'configuracao_invalida': () =>
        const InvalidConfigPage(variable: 'SUPABASE_PUBLISHABLE_KEY'),
  };

  for (final (suffix, size, scale) in [
    ('390', const Size(390, 844), 1.0),
    ('360_fonte200', const Size(360, 800), 2.0),
  ]) {
    for (final MapEntry(key: name, value: build) in screens.entries) {
      testWidgets('RF-M001-09: layout $name em $suffix', (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(),
            home: build(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        expect(tester.takeException(), isNull);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${name}_$suffix.png'),
        );
      });
    }
  }
}
