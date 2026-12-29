import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/rules_version.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/validation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pricing_fixtures.dart';

List<PricingIssue<PricingField>> check(BatchInput input) =>
    issuesOf(validateBatch(input));

List<PricingIssue<PricingField>> one(PricingField field, IssueReason reason) =>
    [(field: field, reason: reason)];

void main() {
  final decimals = <BatchField, BatchInput Function(String?)>{
    BatchField.averagePower: (v) => batch(averagePower: v),
    BatchField.energyTariff: (v) => batch(energyTariff: v),
    BatchField.printerPrice: (v) => batch(printerPrice: v),
    BatchField.printerLifespanHours: (v) => batch(printerLifespanHours: v),
    BatchField.maintenanceCostPerHour: (v) => batch(maintenanceCostPerHour: v),
    BatchField.failureRate: (v) => batch(failureRate: v),
    BatchField.packagingPerPiece: (v) => batch(packagingPerPiece: v),
    BatchField.extraCosts: (v) => batch(extraCosts: v),
  };
  final integers = <BatchField, BatchInput Function(int?)>{
    BatchField.pieces: (v) => batch(pieces: v),
    BatchField.printMinutes: (v) => batch(printMinutes: v),
    BatchField.preparationMinutes: (v) => batch(preparationMinutes: v),
    BatchField.finishingMinutes: (v) => batch(finishingMinutes: v),
    BatchField.assemblyMinutes: (v) => batch(assemblyMinutes: v),
  };

  test('RF-M007-02: aceita o lote completo', () {
    expect(check(batch()), isEmpty);
  });

  for (final MapEntry(key: field, value: change) in decimals.entries) {
    test('RF-M007-02: ${field.name} vazio é "não informado"', () {
      expect(check(change(null)), one(field, IssueReason.missing));
    });
    test('RF-M007-02: ${field.name} negativo é recusado', () {
      expect(check(change('-1')), one(field, IssueReason.negative));
    });
  }

  for (final MapEntry(key: field, value: change) in integers.entries) {
    test('RF-M007-02: ${field.name} vazio é "não informado"', () {
      expect(check(change(null)), one(field, IssueReason.missing));
    });
    test('RF-M007-02: ${field.name} negativo é recusado', () {
      expect(check(change(-1)), one(field, IssueReason.negative));
    });
  }

  for (final (field, input) in [
    (BatchField.averagePower, batch(averagePower: '0')),
    (BatchField.printerLifespanHours, batch(printerLifespanHours: '0')),
    (BatchField.pieces, batch(pieces: 0)),
    (BatchField.printMinutes, batch(printMinutes: 0)),
  ]) {
    test('RF-M007-02: ${field.name} zero é recusado', () {
      expect(check(input), one(field, IssueReason.notPositive));
    });
  }

  for (final (name, input) in [
    ('tarifa', batch(energyTariff: '0')),
    ('impressora', batch(printerPrice: '0')),
    ('manutenção', batch(maintenanceCostPerHour: '0')),
    (
      'tempos',
      batch(preparationMinutes: 0, finishingMinutes: 0, assemblyMinutes: 0),
    ),
    ('hora', batch(laborCostPerHour: '0')),
    ('embalagem', batch(packagingPerPiece: '0')),
    ('adicionais', batch(extraCosts: '0')),
    ('reserva', batch(failureRate: '0')),
    ('custo por kg', batch(materials: [material('10', '0')])),
    ('reserva de 99,99', batch(failureRate: '99.99')),
  ]) {
    test('RF-M007-02: aceita o limite em $name', () {
      expect(check(input), isEmpty);
    });
  }

  test('RF-M007-02: o erro do material indica a linha', () {
    final materials = [material('10', '100'), material(null, '-1')];
    expect(check(batch(materials: materials)), [
      (field: const MaterialWeight(1), reason: IssueReason.missing),
      (field: const MaterialCostPerKg(1), reason: IssueReason.negative),
    ]);
  });

  test('RF-M007-02: sem linha de material é "não informado"', () {
    expect(
      check(batch(materials: [])),
      one(BatchField.materials, IssueReason.missing),
    );
  });

  test('RF-M007-02: material sem peso ao lado de outro com peso', () {
    final materials = [material('0', '100'), material('10', '100')];
    expect(check(batch(materials: materials)), isEmpty);
  });

  test('RF-M007-02: todos os materiais sem peso são recusados', () {
    final materials = [material('0', '100'), material('0.00', '100')];
    expect(
      check(batch(materials: materials)),
      one(BatchField.materials, IssueReason.notPositive),
    );
  });

  test('RF-M007-02: custo por kg é obrigatório mesmo com peso zero', () {
    final materials = [material('0', null), material('10', '100')];
    expect(
      check(batch(materials: materials)),
      one(const MaterialCostPerKg(0), IssueReason.missing),
    );
  });

  for (final rate in ['100', '150']) {
    test('RF-M007-02: reserva de $rate% é recusada', () {
      expect(
        check(batch(failureRate: rate)),
        one(BatchField.failureRate, IssueReason.limitReached),
      );
    });
  }

  BatchInput noTimes({Object? laborCostPerHour, int assembly = 0}) => batch(
    preparationMinutes: 0,
    finishingMinutes: 0,
    assemblyMinutes: assembly,
    laborCostPerHour: laborCostPerHour,
  );

  test('RF-M007-02: sem tempo de trabalho, a hora vazia é aceita', () {
    expect(check(noTimes()), isEmpty);
  });

  test('RF-M007-02: com 1 min, a hora vazia é "não informado"', () {
    expect(
      check(noTimes(assembly: 1)),
      one(BatchField.laborCostPerHour, IssueReason.missing),
    );
  });

  test('RF-M007-02: hora informada é validada mesmo sem tempo', () {
    expect(
      check(noTimes(laborCostPerHour: '-1')),
      one(BatchField.laborCostPerHour, IssueReason.negative),
    );
  });

  test('RF-M007-02: a soma dos tempos só é avaliada com os três', () {
    expect(
      check(batch(finishingMinutes: null, laborCostPerHour: null)),
      one(BatchField.finishingMinutes, IssueReason.missing),
    );
  });

  test('RF-M007-02: devolve os três erros juntos, na ordem do web', () {
    final input = batch(energyTariff: null, pieces: 0, averagePower: '-80');
    expect(check(input), [
      (field: BatchField.pieces, reason: IssueReason.notPositive),
      (field: BatchField.averagePower, reason: IssueReason.negative),
      (field: BatchField.energyTariff, reason: IssueReason.missing),
    ]);
  });

  test('RF-M007-04: a versão das regras é a do web', () {
    expect(pricingRulesVersion, 1);
  });

  for (final (saved, allowed) in [(0, true), (1, true), (2, false)]) {
    test('RF-M007-05, RN-M007-06: versão salva $saved', () {
      expect(canRecalculate(saved), allowed);
    });
  }
}
