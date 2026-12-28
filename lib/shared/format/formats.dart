/// Um formato por linha da §4 da spec 003, iguais aos do web.
///
/// Os separadores são montados sobre o texto do decimal: passar por `double`
/// perderia precisão.
library;

import '../../core/decimal.dart';
import '../../core/decimal_math.dart';
import '../../core/sao_paulo.dart';

/// Valor não informado: nunca vira zero.
const notInformed = '—';

/// Espaço que não separa o número da unidade na quebra de linha.
const _nbsp = '\u00a0';

final _thousands = RegExp(r'\B(?=(\d{3})+$)');

/// Arredonda em [max] casas, mantendo ao menos [min].
String _number(Decimal value, int min, int max) {
  final rounded = roundDecimal(value, max).value;
  final negative = rounded.startsWith('-');
  final [integer, ...rest] = (negative ? rounded.substring(1) : rounded).split(
    '.',
  );
  final fraction = (rest.firstOrNull ?? '').padRight(min, '0');
  final grouped = integer.replaceAll(_thousands, '.');
  final sign = negative ? '-' : '';
  return fraction.isEmpty ? '$sign$grouped' : '$sign$grouped,$fraction';
}

String _money(Decimal value, [int min = 2, int max = 2]) {
  final number = _number(value, min, max);
  return number.startsWith('-')
      ? '-R\$$_nbsp${number.substring(1)}'
      : 'R\$$_nbsp$number';
}

String _optional<T>(T? value, String Function(T) format) =>
    value == null ? notInformed : format(value);

/// Número sem unidade, para mensagens como a de limite.
String formatNumber(Decimal value) => _number(value, 0, 6);

/// Texto de um campo em repouso: com milhar e as casas do campo.
String formatFieldNumber(Decimal value, int decimals) {
  final [integer, ...fraction] = toInputText(value, decimals).split(',');
  final grouped = integer.replaceAll(_thousands, '.');
  return [grouped, ...fraction].join(',');
}

String formatMoney(Decimal? value) => _optional(value, _money);

String formatCostPerGram(Decimal? value) =>
    _optional(value, (v) => '${_money(v, 4, 4)}/g');

String formatCostPerKg(Decimal? value) =>
    _optional(value, (v) => '${_money(v)}/kg');

String formatCostPerHour(Decimal? value) =>
    _optional(value, (v) => '${_money(v, 2, 4)}/h');

String formatTariff(Decimal? value) =>
    _optional(value, (v) => '${_money(v, 2, 6)}/kWh');

/// Recebe `12.5` para exibir `12,50%`.
String formatPercent(Decimal? value) =>
    _optional(value, (v) => '${_number(v, 2, 2)}%');

String formatWeight(Decimal? value) =>
    _optional(value, (v) => '${_number(v, 0, 2)}${_nbsp}g');

String formatPower(Decimal? value) =>
    _optional(value, (v) => '${_number(v, 0, 2)}${_nbsp}W');

String formatEnergy(Decimal? value) =>
    _optional(value, (v) => '${_number(v, 3, 3)}${_nbsp}kWh');

/// Vida útil, em horas inteiras.
String formatHours(int? value) => _optional(
  value,
  (v) => '${v.toString().replaceAll(_thousands, '.')}${_nbsp}h',
);

/// Tempo em minutos; a parte zerada é omitida.
String formatDuration(int? totalMinutes) => _optional(totalMinutes, (total) {
  final hours = total ~/ 60;
  final minutes = total % 60;
  return [
    if (hours > 0) '$hours${_nbsp}h',
    if (minutes > 0 || hours == 0) '$minutes${_nbsp}min',
  ].join(' ');
});

final _dateOnly = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// Instante ISO, no dia de São Paulo, ou data sem hora, que não muda de dia.
String formatDate(String? value) => _optional(value, (text) {
  if (_dateOnly.hasMatch(text)) return text.split('-').reversed.join('/');
  final date = inSaoPaulo(DateTime.parse(text));
  String two(int part) => part.toString().padLeft(2, '0');
  return '${two(date.day)}/${two(date.month)}/${date.year}';
});
