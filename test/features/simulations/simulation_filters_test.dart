import 'package:controla_fluxo_3d/core/sao_paulo.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('RN-009-22: o dia começa e termina em São Paulo', () {
    expect(saoPauloDayStart('2026-12-24'), '2026-12-24T03:00:00.000Z');
    expect(saoPauloDayStart('2026-12-24', 1), '2026-12-25T03:00:00.000Z');
    expect(saoPauloDayStart('2026-01-31', 1), '2026-02-01T03:00:00.000Z');
    expect(saoPauloDayStart('2026-12-31', 1), '2027-01-01T03:00:00.000Z');
  });

  test('CA-M009-14: 23h30 em São Paulo entra no filtro daquele dia', () {
    final created = DateTime.parse('2026-12-25T02:30:00Z');
    final start = DateTime.parse(saoPauloDayStart('2026-12-24'));
    final end = DateTime.parse(saoPauloDayStart('2026-12-24', 1));

    expect(created.isBefore(start), isFalse);
    expect(created.isBefore(end), isTrue);
  });

  test('RF-M009-02: a ordem não conta e o período conta uma vez', () {
    const ordered = SimulationFilters(sort: SimulationSort.name);
    expect(ordered.activeCount, 0);
    expect(ordered, isNot(const SimulationFilters()));

    const all = SimulationFilters(
      status: SimulationStatus.approved,
      channel: (id: 'c', name: 'Shopee'),
      printer: (id: 'p', name: 'A1 Mini'),
      materialType: (id: 't', name: 'PLA'),
      from: '2026-12-01',
      to: '2026-12-31',
    );
    expect(all.activeCount, 5);
    expect(
      all.summary,
      'aprovadas, canal Shopee, impressora A1 Mini, material PLA, '
      'de 01/12/2026 a 31/12/2026',
    );
  });

  test('RN-009-23: período invertido é reconhecido', () {
    expect(
      const SimulationFilters(
        from: '2026-12-02',
        to: '2026-12-01',
      ).periodInverted,
      isTrue,
    );
    expect(
      const SimulationFilters(
        from: '2026-12-01',
        to: '2026-12-01',
      ).periodInverted,
      isFalse,
    );
    expect(const SimulationFilters(from: '2026-12-02').periodInverted, isFalse);
  });
}
