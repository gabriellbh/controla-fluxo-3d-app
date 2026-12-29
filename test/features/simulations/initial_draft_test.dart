import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/initial_draft.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'simulation_fixtures.dart';

void main() {
  test('RF-M008-02: impressora e canal padrão e os valores iniciais', () {
    final current = initialDraft(
      sources(
        printers: [
          printer(id: 'x', isDefault: false),
          printer(),
        ],
        channels: [
          channel(id: 'ml', isDefault: false),
          channel(),
        ],
      ),
      null,
    );
    expect(current.printerId, 'a1');
    expect(current.channelId, 'shopee');
    expect(current.pieces, 1);
    expect(current.printMinutes, isNull);
    expect(current.preparationMinutes, 0);
    expect(current.finishingMinutes, 0);
    expect(current.assemblyMinutes, 0);
    expect(current.extraCosts, d('0'));
    expect(current.unitsPerOrder, 1);
    expect(current.priceMode, PriceMode.margin);
    expect(current.averagePower, isNull);
    expect(current.margin, isNull);
    expect(current.materials, [row(materialTypeId: null, weight: null)]);
  });

  test('RF-M008-02: sem padrão, impressora e canal começam vazios', () {
    final current = initialDraft(
      sources(printers: [printer(isDefault: false)], channels: []),
      null,
    );
    expect(current.printerId, isNull);
    expect(current.channelId, isNull);
  });

  MaterialDraft material(LastMaterial? last) =>
      initialDraft(sources(rolls: [roll()]), last).materials.single;

  test('RN-M008-07: o material e o rolo da última simulação', () {
    expect(
      material((materialTypeId: 'pla', rollId: 'r1')),
      row(rollId: 'r1', weight: null),
    );
  });

  test('RN-M008-07: rolo indisponível vale o custo padrão do tipo', () {
    expect(
      material((materialTypeId: 'pla', rollId: 'gone')),
      row(weight: null),
    );
  });

  test('RN-M008-07: tipo indisponível ou nenhuma simulação, campo vazio', () {
    final empty = row(materialTypeId: null, weight: null);
    expect(material((materialTypeId: 'gone', rollId: 'r1')), empty);
    expect(material(null), empty);
  });
}
