import 'dart:convert';
import 'dart:io';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/shared/format/formats.dart';
import 'package:controla_fluxo_3d/shared/format/spoken.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _vectors = jsonDecode(
  File('test/fixtures/web_formats.json').readAsStringSync(),
) as Map<String, Object?>;

Decimal? _decimal(Object? input) =>
    input == null ? null : Decimal(input as String);

final _formats = <String, String Function(Object?)>{
  'money': (v) => formatMoney(_decimal(v)),
  'costPerGram': (v) => formatCostPerGram(_decimal(v)),
  'costPerKg': (v) => formatCostPerKg(_decimal(v)),
  'costPerHour': (v) => formatCostPerHour(_decimal(v)),
  'tariff': (v) => formatTariff(_decimal(v)),
  'percent': (v) => formatPercent(_decimal(v)),
  'weight': (v) => formatWeight(_decimal(v)),
  'power': (v) => formatPower(_decimal(v)),
  'energy': (v) => formatEnergy(_decimal(v)),
  'hours': (v) => formatHours(v as int?),
  'duration': (v) => formatDuration(v as int?),
  'date': (v) => formatDate(v as String?),
};

void main() {
  test('CA-M003-08: há formato para cada grupo de vetores', () {
    expect(_formats.keys, unorderedEquals(_vectors.keys));
  });

  for (final locale in const [Locale('pt', 'BR'), Locale('en', 'US')]) {
    testWidgets('CA-M003-08: iguais aos do web com o aparelho em $locale', (
      tester,
    ) async {
      tester.platformDispatcher.localeTestValue = locale;
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);

      for (final MapEntry(key: name, value: cases) in _vectors.entries) {
        for (final [input, output] in (cases! as List).cast<List<Object?>>()) {
          expect(_formats[name]!(input), output, reason: '$name($input)');
        }
      }
    });
  }

  for (final (formatted, spoken) in [
    ('R\$\u00a00,1100/g', 'R\$\u00a00,1100 por grama'),
    ('R\$\u00a0110,00/kg', 'R\$\u00a0110,00 por quilo'),
    ('R\$\u00a00,40/h', 'R\$\u00a00,40 por hora'),
    ('R\$\u00a00,95/kWh', 'R\$\u00a00,95 por quilowatt-hora'),
    ('80\u00a0W', '80 watts'),
    ('1\u00a0W', '1 watt'),
    ('1.250\u00a0g', '1.250 gramas'),
    ('1\u00a0g', '1 grama'),
    ('0,440\u00a0kWh', '0,440 quilowatts-hora'),
    ('6.000\u00a0h', '6.000 horas'),
    ('1\u00a0h 1\u00a0min', '1 hora 1 minuto'),
    ('5\u00a0h 30\u00a0min', '5 horas 30 minutos'),
    ('—', 'não informado'),
    ('12,50%', '12,50%'),
    ('R\$\u00a01.234,56', 'R\$\u00a01.234,56'),
    ('23/12/2026', '23/12/2026'),
  ]) {
    test('RNF-M003-02: "$formatted" é lido como "$spoken"', () {
      expect(spokenText(formatted), spoken);
    });
  }
}
