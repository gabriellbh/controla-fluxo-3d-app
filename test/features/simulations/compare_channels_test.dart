import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/compare_channels.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulate.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'simulation_fixtures.dart';

final _ml = channel(
  id: 'ml',
  name: 'Mercado Livre',
  commission: '18.00',
  fixedFee: '10.00',
  fixedFeeBasis: FixedFeeBasis.perOrder,
  targetMargin: '20.00',
  packagingCost: '3.00',
  isDefault: false,
);
final _fair = channel(
  id: 'feira',
  name: 'Feira',
  packagingCost: '0.00',
  isDefault: false,
);
final _all = sources(channels: [channel(), _ml, _fair, unconfigured()]);

List<String> _names(ChannelComparisons result) => [
  for (final item in result.rows) item.channel.name,
];

ChannelComparison _line(SimulationDraft current, String id) => compareChannels(
  current,
  _all,
).rows.firstWhere((item) => item.channel.id == id);

void main() {
  test('RF-M008-11: o escolhido primeiro e os outros por nome', () {
    final result = compareChannels(draft(), _all);
    expect(_names(result), ['Shopee', 'Feira', 'Mercado Livre']);
    expect(
      [for (final row in result.rows) row.isSelected],
      [true, false, false],
    );
  });

  test('RF-M008-11: o nome com acento segue a ordem alfabética', () {
    final result = compareChannels(
      draft(),
      sources(
        channels: [
          channel(),
          channel(id: 'z', name: 'Zoom'),
          channel(id: 'e', name: 'Étsy'),
          channel(id: 'a', name: 'amazon'),
        ],
      ),
    );
    expect(_names(result), ['Shopee', 'amazon', 'Étsy', 'Zoom']);
  });

  final cases = <String, SimulationDraft Function(String? id)>{
    'margem': (id) => draft(channelId: id),
    'markup': (id) =>
        draft(channelId: id, priceMode: PriceMode.markup, markup: '100'),
    'embalagem ajustada': (id) =>
        draft(channelId: id, packaging: adjusted('2.50')),
    'unidades': (id) => draft(channelId: id, unitsPerOrder: 3),
  };
  for (final MapEntry(key: name, value: build) in cases.entries) {
    test('CA-M008-13: a linha é igual a escolher o canal ($name)', () {
      final chosen = simulate(build('ml'), _all);
      final line = _line(build('shopee'), 'ml');
      expect(line.unitCost, chosen.cost!.unitCost);
      expect(line.quote, chosen.quote);
    });
  }

  test('CA-M008-13: ajustes do escolhido não passam para os outros', () {
    final current = draft(
      commission: adjusted('50'),
      tax: adjusted('1'),
      fixedFee: adjusted('0'),
      fixedFeeBasis: const Adjustment(FixedFeeBasis.perOrder),
      margin: adjusted('5'),
    );
    expect(_line(current, 'ml').quote, _line(draft(), 'ml').quote);
    expect(
      _line(current, 'shopee').quote,
      isNot(_line(draft(), 'shopee').quote),
    );
    // Escolhido na comparação, o preço é o da linha (RN-008-08).
    expect(
      simulate(withChannel(current, 'ml'), _all).quote,
      _line(current, 'ml').quote,
    );
  });

  test('RN-008-02: cada canal usa a própria embalagem; a ajustada vale para '
      'todos', () {
    expect(
      _line(draft(), 'ml').unitCost,
      isNot(_line(draft(), 'feira').unitCost),
    );
    final current = draft(packaging: adjusted('2.50'));
    expect(_line(current, 'ml').unitCost, _line(current, 'feira').unitCost);
  });

  test('RN-008-15: as unidades valem para todo canal com taxa por pedido', () {
    final five = draft(unitsPerOrder: 5);
    expect(
      _line(five, 'ml').quote.minimum,
      isNot(_line(draft(), 'ml').quote.minimum),
    );
    expect(_line(five, 'feira').quote, _line(draft(), 'feira').quote);
  });

  test('RN-008-14: não configurados ficam de fora e são contados', () {
    expect(compareChannels(draft(), _all).unconfigured, 1);
  });

  test('RN-008-14: o escolhido não configurado aparece quando completo', () {
    SimulationDraft current({bool full = true}) => draft(
      channelId: 'other',
      packaging: adjusted('1.00'),
      commission: adjusted('10'),
      tax: adjusted('0'),
      fixedFee: adjusted('0'),
      margin: full ? adjusted('20') : null,
    );
    final complete = compareChannels(current(), _all);
    expect(_names(complete), ['Outros', 'Feira', 'Mercado Livre', 'Shopee']);
    expect(complete.unconfigured, 0);

    final partial = compareChannels(current(full: false), _all);
    expect(_names(partial), ['Feira', 'Mercado Livre', 'Shopee']);
    expect(partial.unconfigured, 0);
  });

  test('RN-008-16: erro só no escolhido não esconde os outros', () {
    final result = compareChannels(draft(margin: adjusted('90')), _all);
    expect(_names(result), ['Feira', 'Mercado Livre']);
  });

  test('RN-008-16: sem custo, não há linha', () {
    expect(compareChannels(draft(pieces: null), _all).rows, isEmpty);
  });
}
