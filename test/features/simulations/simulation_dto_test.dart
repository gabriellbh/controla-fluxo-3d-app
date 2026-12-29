import 'dart:convert';
import 'dart:io';

import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/simulations/data/simulation_dto.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulate.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

import 'simulation_fixtures.dart';

/// Gerado pelo código do web sobre o mesmo exemplo.
final web = jsonDecode(
  File('test/fixtures/web_simulation.json').readAsStringSync(),
) as Map<String, dynamic>;

const SimulationDetails details = (
  name: 'Suporte',
  description: 'Peça',
  notes: null,
  extraCostsDescription: 'Ímã',
  status: SimulationStatus.approved,
);

SimulationSnapshot snapshotOf(SimulationDraft current) =>
    toSnapshot(details, current, simulate(current, sources(rolls: [roll()])))!;

final reference = draft();
final adjustedDraft = draft(
  materials: [
    row(rollId: 'r1'),
    row(weight: '33.33'),
  ],
  averagePower: adjusted('90.00'),
  margin: adjusted('25.00'),
  fixedFeeBasis: const Adjustment(FixedFeeBasis.perOrder),
  unitsPerOrder: 3,
  pieces: 7,
);

/// A linha como o `select` do detalhe a devolve.
Map<String, dynamic> rowOf(SimulationSnapshot snapshot) => {
  ...simulationParams(snapshot),
  'id': 'sim-1',
  'version': 2,
  'created_at': '2026-12-29T12:00:00Z',
  'updated_at': '2026-12-29T13:00:00Z',
  'creator': {'name': 'Ana'},
  'editor': {'name': 'Bia'},
  'materials': [
    for (final (index, line) in materialParams(
      snapshot,
    ).indexed.toList().reversed)
      {...line, 'position': index + 1},
  ],
};

void main() {
  for (final (name, current) in [
    ('reference', reference),
    ('adjusted', adjustedDraft),
  ]) {
    test('CA-M008-02: grava as mesmas colunas do web ($name)', () {
      final expected = web[name] as Map<String, dynamic>;
      final snapshot = snapshotOf(current);
      expect(simulationParams(snapshot), expected['p_simulation']);
      expect(materialParams(snapshot), expected['p_materials']);
    });
  }

  test('RF-M008-17: a linha volta como o retrato salvo, com a autoria', () {
    final saved = snapshotOf(adjustedDraft);
    final simulation = toSimulation(rowOf(saved));

    expect(simulation.info.target, (id: 'sim-1', version: 2));
    expect(simulation.info.createdBy, 'Ana');
    expect(simulation.info.updatedBy, 'Bia');
    expect(simulation.snapshot.details, details);
    expect(simulationParams(simulation.snapshot), simulationParams(saved));
    expect(materialParams(simulation.snapshot), materialParams(saved));
  });

  test('RN-M008-02: a participação é a única coisa derivada', () {
    final saved = snapshotOf(reference);
    final costing = toSimulation(rowOf(saved)).snapshot.costing;
    for (final component in CostComponent.values) {
      expect(
        costing.cost.components[component],
        saved.costing.cost.components[component],
        reason: component.name,
      );
    }
    expect(costing.quote, saved.costing.quote);
  });

  test('RF-M008-17: campo ajustado desconhecido é ignorado', () {
    final row = rowOf(snapshotOf(reference));
    row['adjusted_fields'] = ['tax', 'something_new'];
    expect(toSimulation(row).snapshot.costing.adjustedFields, [
      AdjustedField.tax,
    ]);
  });

  test('RF-M008-16: margem não aplicável continua sem valor na lista', () {
    final summary = toSimulationSummary({
      'id': 'a',
      'name': 'Suporte',
      'created_at': '2026-12-29T12:00:00Z',
      'status': 'under_review',
      'printer_name': 'A1',
      'sales_channel_name': 'Shopee',
      'pieces': 4,
      'unit_cost': '10.2',
      'suggested_price': '28.4',
      'net_margin_percent': null,
    });
    expect(summary.netMargin, isNull);
    expect(summary.status, SimulationStatus.underReview);
  });
}
