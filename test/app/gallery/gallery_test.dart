import 'dart:io';

import 'package:controla_fluxo_3d/app/gallery/component_gallery_page.dart';
import 'package:controla_fluxo_3d/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, {required double scale}) async {
  tester.view
    ..physicalSize = const Size(360, 800)
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(theme: buildAppTheme(), home: const ComponentGalleryPage()),
  );
}

/// Rola a galeria inteira; um estouro em qualquer trecho vira exceção.
Future<void> _scrollThrough(
  WidgetTester tester,
  Future<void> Function() onStop,
) async {
  final position = tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position;
  while (true) {
    expect(tester.takeException(), isNull);
    await onStop();
    if (position.pixels >= position.maxScrollExtent) break;
    position.jumpTo((position.pixels + 250).clamp(0, position.maxScrollExtent));
    await tester.pump();
  }
}

void main() {
  test('RF-M003-09: todo componente está na galeria', () {
    final declared = <String>{};
    final names = RegExp(
      r'^(?:class (Cf\w+) extends \w*Widget|Future<\S+ (showCf\w+))',
      multiLine: true,
    );
    for (final file in Directory(
      'lib/shared/components',
    ).listSync().whereType<File>()) {
      for (final match in names.allMatches(file.readAsStringSync())) {
        declared.add(match[1] ?? match[2]!);
      }
    }
    final gallery = File('lib/app/gallery/component_gallery_page.dart')
        .readAsStringSync();

    expect(
      declared,
      containsAll([
        'CfTabHeader',
        'CfFilterButton',
        'CfDateField',
        'CfDurationField',
        'showCfActionSheet',
        'showCfConfirm',
      ]),
    );
    expect(
      declared.where((name) => !RegExp('\\b$name\\b').hasMatch(gallery)),
      isEmpty,
    );
  });

  for (final scale in <double>[1, 2]) {
    testWidgets('CA-M003-07: sem estouro em 360 px com fonte em $scale×', (
      tester,
    ) async {
      await _pump(tester, scale: scale);
      await _scrollThrough(tester, () async {});
    });

    testWidgets('RNF-M003-01: toque, rótulos e contraste em $scale×', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, scale: scale);

      await _scrollThrough(tester, () async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      });
      semantics.dispose();
    });
  }

  for (final label in ['Folha', 'Diálogo', 'Ações', 'Confirmar']) {
    testWidgets('CA-M003-07: "$label" sem estouro em 360 px e 2×', (
      tester,
    ) async {
      await _pump(tester, scale: 2);
      await tester.scrollUntilVisible(
        find.widgetWithText(TextButton, 'Abrir: $label'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Abrir: $label'));
      // O botão "Salvando" gira sem parar: `pumpAndSettle` não terminaria.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(tester.takeException(), isNull);
    });
  }
}
