import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel_rules.dart';
import 'package:flutter_test/flutter_test.dart';

Decimal d(String value) => Decimal(value);

void main() {
  test('RF-006-08: soma só os valores informados', () {
    expect(percentSum([d('14.00'), null, d('30.5')]), d('44.5'));
    expect(percentSum([null, null, null]), d('0'));
  });

  test('RNF-006-02: a soma é exata', () {
    expect(percentSum([d('0.10'), d('0.20'), null]), d('0.3'));
  });

  test('CA-M006-02: 50 + 20 + 30 é recusado, e com 29,99 aceito', () {
    expect(isPercentSumValid(d('50'), d('20'), d('30')), isFalse);
    expect(isPercentSumValid(d('50'), d('20'), d('29.99')), isTrue);
  });

  test('RN-006-03: acima de 100% é recusado', () {
    expect(isPercentSumValid(d('99.99'), d('99.99'), d('0')), isFalse);
  });

  test('RF-M006-05: só a situação diferente de "ativos" conta', () {
    expect(const ChannelFilters().activeCount, 0);
    expect(
      const ChannelFilters(status: ChannelStatus.all).summary,
      'ativos e arquivados',
    );
    expect(const ChannelFilters(status: ChannelStatus.archived).activeCount, 1);
  });
}
