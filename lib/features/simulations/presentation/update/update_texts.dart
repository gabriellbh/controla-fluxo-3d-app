/// O que o aviso e a tela de atualização dizem.
library;

import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../shared/format/formats.dart';
import '../../../channels/domain/channel.dart';
import '../../domain/parameter_update.dart';
import '../../domain/simulation.dart';
import '../form/simulation_values.dart';

/// O que os cadastros de hoje mudariam nos [values] de um registro salvo, sem
/// substitutos escolhidos. Nulo sem nada salvo.
UpdatePlan? pendingPlan(SimulationValues values, SimulationSources registry) {
  final saved = values.saved;
  if (saved == null) return null;
  return planUpdate(readValues(values).draft, registry, saved, noSubstitutes);
}

/// Os itens salvos, ainda escolhidos, que deixaram de estar disponíveis.
List<String> archivedTexts(SimulationValues values, UpdatePlan plan) {
  final saved = values.saved!;
  final unavailable = plan.unavailable;
  return [
    if (unavailable.printer)
      'A impressora ${saved.printer.name} foi arquivada.',
    for (final index in unavailable.lines)
      'O rolo ${_line(values, index)?.rollLabel ?? ''} foi arquivado.',
    if (unavailable.channel) 'O canal ${saved.channel.name} foi arquivado.',
  ];
}

SavedLine? _line(SimulationValues values, int index) {
  final lines = values.saved?.lines ?? const [];
  final savedLine = values.materials[index].savedLine;
  return savedLine != null && savedLine < lines.length
      ? lines[savedLine]
      : null;
}

const _labels = {
  Parameter.printerPrice: 'Valor da impressora',
  Parameter.lifespan: 'Vida útil',
  Parameter.maintenance: 'Manutenção por hora',
  Parameter.power: 'Potência média',
  Parameter.tariff: 'Tarifa de energia',
  Parameter.labor: 'Valor da hora',
  Parameter.failureRate: 'Reserva para falhas',
  Parameter.packaging: 'Embalagem por peça',
  Parameter.commission: 'Comissão',
  Parameter.tax: 'Imposto',
  Parameter.fixedFee: 'Taxa fixa',
  Parameter.fixedFeeBasis: 'Forma da taxa fixa',
  Parameter.margin: 'Margem',
};

String parameterLabel(Parameter parameter) =>
    _labels[parameter] ?? 'Custo do material';

/// O material leva o nome do rolo ou do tipo da linha.
String changeLabel(SimulationValues values, ParameterChange change) {
  final index = change.line;
  if (index == null) return parameterLabel(change.parameter);
  final line = _line(values, index);
  if (line == null) return 'Material ${index + 1}';
  final roll = line.rollLabel;
  return roll == null ? 'Custo padrão de ${line.materialName}' : 'Rolo $roll';
}

String valueText(Parameter parameter, Object? value) {
  if (parameter == Parameter.fixedFeeBasis) {
    return switch (value) {
      FixedFeeBasis.perUnit => 'Por unidade',
      FixedFeeBasis.perOrder => 'Por pedido',
      _ => '—',
    };
  }
  final number = value as Decimal?;
  return switch (parameter) {
    Parameter.material => formatCostPerGram(
      number == null
          ? null
          : divideDecimals(number, Decimal('1000'), scale: 40),
    ),
    Parameter.printerPrice ||
    Parameter.packaging ||
    Parameter.fixedFee => formatMoney(number),
    Parameter.lifespan => formatHours(
      number == null ? null : int.parse(number.value.split('.').first),
    ),
    Parameter.maintenance || Parameter.labor => formatCostPerHour(number),
    Parameter.power => formatPower(number),
    Parameter.tariff => formatTariff(number!),
    _ => formatPercent(number),
  };
}

/// Como "+R\$ 0,33"; zero não leva sinal.
String moneyDifference(Decimal difference) {
  final sign = compareDecimals(difference, Decimal('0'));
  if (sign == 0) return formatMoney(difference);
  return sign > 0
      ? '+${formatMoney(difference)}'
      : '−${formatMoney(subtractDecimals(Decimal('0'), difference))}';
}
