import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'rules.dart';

Map<String, String> _libSources() => {
  for (final file in Directory(
    'lib',
  ).listSync(recursive: true).whereType<File>())
    if (file.path.endsWith('.dart') && !isGenerated(file.path))
      file.path.replaceAll(r'\', '/'): file.readAsStringSync(),
};

void main() {
  group('lib/', () {
    test('RN-M001-02: não usa double nem num fora do visual', () {
      expect(doubleViolations(_libSources()), isEmpty);
    });

    test('RF-M001-01: respeita as fronteiras de importação', () {
      expect(importViolations(_libSources()), isEmpty);
    });

    test('RF-M003-07: nenhuma tela escreve cor ou tamanho', () {
      expect(styleViolations(_libSources()), isEmpty);
    });
  });

  test('DA13: nenhuma feature conhece `products`', () {
    final sources = _libSources()
      ..removeWhere(
        (path, _) =>
            !path.startsWith('lib/features/') ||
            path.startsWith('lib/features/products/'),
      );
    final imports = RegExp(
      r'''^import\s+['"][^'"]*/products/''',
      multiLine: true,
    );
    expect([
      for (final MapEntry(key: path, value: source) in sources.entries)
        if (imports.hasMatch(source)) path,
    ], isEmpty);
  });

  group('a verificação reprova', () {
    for (final line in [
      'final c = Color(0xFF000000);',
      'final c = Color.fromARGB(255, 0, 0, 0);',
      'final c = Colors.red;',
      'final s = TextStyle(fontSize: 12);',
      'const p = EdgeInsets.all(16);',
      'const p = EdgeInsets.fromLTRB(0, 0, 0, 8);',
      'const b = SizedBox(height: 24);',
      'const r = Radius.circular(8);',
      'final b = BoxConstraints(minHeight: 56);',
    ]) {
      test('RF-M003-07: $line', () {
        expect(
          styleViolations({'lib/features/a/presentation/x.dart': line}),
          isNotEmpty,
        );
      });
    }

    test('RF-M003-07: aceita tokens, zero e o código do design', () {
      expect(
        styleViolations({
          'lib/features/a/presentation/x.dart':
              'final a = [EdgeInsets.all(AppSpacing.lg), Colors.transparent, '
              'SizedBox(height: 0), EdgeInsets.zero];',
          'lib/shared/components/a.dart': 'const b = SizedBox(height: 6);',
          'lib/app/theme/a.dart': 'const c = Color(0xFF000000);',
        }),
        isEmpty,
      );
    });

    test('RF-M003-07: cor escrita é recusada também no componente', () {
      expect(
        styleViolations({'lib/shared/components/a.dart': 'Color(0xFF000000)'}),
        isNotEmpty,
      );
    });
    for (final line in [
      'double price = 1;',
      'num? weight;',
      'final x = value.toDouble();',
      "final y = double.parse('1.5');",
      r"final z = '${double.tryParse(a)}';",
    ]) {
      test('RN-M001-02: $line', () {
        expect(doubleViolations({'lib/core/a.dart': line}), isNotEmpty);
      });
    }

    test('RN-M001-02: ignora comentário, texto e pasta visual', () {
      expect(
        doubleViolations({
          'lib/core/a.dart': "// double\n/* num */\nfinal s = 'double num';",
          'lib/app/theme/a.dart': 'double gap = 8;',
          'lib/shared/components/a.dart': 'double fraction = 0.5;',
        }),
        isEmpty,
      );
    });

    for (final MapEntry(key: path, value: source) in {
      'lib/features/a/domain/x.dart': "import 'package:flutter/material.dart';",
      'lib/features/b/domain/x.dart': "import 'dart:convert';",
      'lib/features/c/domain/x.dart': "import '../data/y.dart';",
      'lib/features/d/presentation/x.dart':
          "import 'package:supabase_flutter/supabase_flutter.dart';",
      'lib/features/materials/data/x.dart':
          "import '../../printers/domain/y.dart';",
      'lib/features/e/data/x.dart': 'final a = getIt<A>();',
      'lib/core/x.dart': "import 'package:decimal/decimal.dart';",
    }.entries) {
      test('RF-M001-01: $path com $source', () {
        expect(importViolations({path: source}), isNotEmpty);
      });
    }

    test('RF-M001-01: aceita as importações permitidas', () {
      expect(
        importViolations({
          'lib/core/decimal_math.dart':
              "import 'package:decimal/decimal.dart';",
          'lib/features/a/data/x.dart':
              "import 'package:supabase_flutter/supabase_flutter.dart';",
          'lib/features/printers/domain/x.dart':
              "import '../../materials/domain/y.dart';",
          'lib/app/injection.dart': 'final getIt = GetIt.instance;',
        }),
        isEmpty,
      );
    });
  });
}
