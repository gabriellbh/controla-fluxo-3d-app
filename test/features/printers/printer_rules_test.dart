import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/features/printers/domain/printer_rules.dart';
import 'package:flutter_test/flutter_test.dart';

Decimal? d(String? value) => value == null ? null : Decimal(value);

void main() {
  const price = MissingField.purchasePrice;
  const hours = MissingField.lifespanHours;
  const power = MissingField.defaultPower;

  // As mesmas oito combinações do pgTAP do web.
  for (final (p, h, w, missing) in [
    (null, null, null, [price, hours, power]),
    (null, null, '80', [price, hours]),
    (null, 6000, null, [price, power]),
    (null, 6000, '80', [price]),
    ('0', null, null, [hours, power]),
    ('0', null, '80', [hours]),
    ('0', 6000, null, [power]),
    ('0', 6000, '80', <MissingField>[]),
  ]) {
    test('RN-004-01: valor $p, vida $h, potência $w', () {
      expect(
        missingForSimulation(
          purchasePrice: d(p),
          lifespanHours: h,
          defaultPower: d(w),
        ),
        missing,
      );
    });
  }

  test('CA-M004-02: R\$ 2.400,00 em 6.000 h dá R\$ 0,40 por hora', () {
    expect(depreciationPerHour(d('2400.00'), 6000), d('0.4'));
  });

  test('RN-004-09: valor zero é informado e dá zero', () {
    expect(depreciationPerHour(d('0.00'), 6000), d('0'));
  });

  for (final (p, h) in [
    (null, 6000),
    ('2400', null),
    (null, null),
    ('2400', 0),
  ]) {
    test('RN-004-09: sem os dois, não é informada ($p, $h)', () {
      expect(depreciationPerHour(d(p), h), isNull);
    });
  }

  for (final (max, averages, valid) in [
    ('150', ['80', '75'], true),
    ('80', ['80.00', null], true),
    ('79.99', ['80'], false),
    ('100', ['80', '100.01'], false),
    (null, ['80'], true),
    ('150', <String>[], true),
  ]) {
    test('CA-M004-04: máxima $max contra médias $averages', () {
      expect(isMaxPowerValid(d(max), averages.map(d)), valid);
    });
  }

  group('suggestPower (RN-004-02 e 03)', () {
    String? suggest(List<({String materialTypeId, Decimal weight})> used) =>
        suggestPower(
          defaultPower: Decimal('90'),
          materialPowers: [
            (materialTypeId: 'pla', materialName: 'PLA', power: Decimal('80')),
            (
              materialTypeId: 'petg',
              materialName: 'PETG',
              power: Decimal('75'),
            ),
          ],
          materials: used,
        )?.value;
    ({String materialTypeId, Decimal weight}) use(String id, String weight) =>
        (materialTypeId: id, weight: Decimal(weight));

    test('RN-004-02: PETG sugere a potência dele', () {
      expect(suggest([use('petg', '50')]), '75');
    });

    test('RN-004-02: tipo sem potência, ou sem material, usa a padrão', () {
      expect(suggest([use('abs', '50')]), '90');
      expect(suggest([]), '90');
    });

    test('RN-004-03: soma os pesos de vários rolos do mesmo tipo', () {
      expect(
        suggest([use('pla', '60'), use('petg', '40'), use('petg', '40')]),
        '75',
      );
    });

    test('RN-004-03: a soma é exata, e no empate vale a maior', () {
      expect(
        suggest([use('pla', '0.3'), use('petg', '0.1'), use('petg', '0.2')]),
        '80',
      );
    });
  });
}
