import '../../../../core/decimal.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../domain/channel.dart';
import '../../domain/channel_rules.dart';

/// O que foi lido dos campos; a igualdade diz se há algo a perder.
typedef ChannelValues = ({
  String name,
  ParseResult commission,
  ParseResult tax,
  ParseResult margin,
  ParseResult fee,
  FixedFeeBasis? basis,
  ParseResult packaging,
  String notes,
});

const _empty = ParsedDecimal(null);

const ChannelValues emptyChannelValues = (
  name: '',
  commission: _empty,
  tax: _empty,
  margin: _empty,
  fee: _empty,
  basis: null,
  packaging: _empty,
  notes: '',
);

ChannelValues channelValuesOf(Channel channel) => (
  name: channel.name,
  commission: ParsedDecimal(channel.commission),
  tax: ParsedDecimal(channel.tax),
  margin: ParsedDecimal(channel.targetMargin),
  fee: ParsedDecimal(channel.fixedFee),
  basis: channel.fixedFeeBasis,
  packaging: ParsedDecimal(channel.packagingCost),
  notes: channel.notes ?? '',
);

Decimal? decimalOf(ParseResult parsed) =>
    parsed is ParsedDecimal ? parsed.value : null;

const percentSumMessage =
    'A soma de comissão, imposto e margem deve ser menor que 100%.';
const basisMessage = 'Escolha como a taxa fixa é cobrada.';

final _maxPercent = Decimal('99.99');
final _maxMoney = Decimal('999999.99');

/// Só quando os três são válidos: campo vazio tem a própria mensagem.
String? percentSumError(ChannelValues values) {
  final commission = decimalOf(values.commission);
  final tax = decimalOf(values.tax);
  final margin = decimalOf(values.margin);
  if (commission == null || tax == null || margin == null) return null;
  return isPercentSumValid(commission, tax, margin) ? null : percentSumMessage;
}

/// Taxa maior que zero pede a forma de cobrança.
String? basisError(ChannelValues values) {
  final fee = decimalOf(values.fee);
  if (fee == null || values.basis != null) return null;
  return fee.value.contains(RegExp('[1-9]')) ? basisMessage : null;
}

/// Por campo, na ordem da tela.
Map<String, String> validateChannel(ChannelValues values) {
  String? percent(ParseResult parsed) =>
      decimalError(parsed, decimals: 2, required: true, max: _maxPercent);
  String? money(ParseResult parsed) =>
      decimalError(parsed, decimals: 2, required: true, max: _maxMoney);

  return {
    'name': ?textError(values.name, required: true, maxLength: 100),
    'commission': ?percent(values.commission),
    'tax': ?percent(values.tax),
    'margin': ?(percent(values.margin) ?? percentSumError(values)),
    'fee': ?money(values.fee),
    'basis': ?basisError(values),
    'packaging': ?money(values.packaging),
    'notes': ?textError(values.notes, maxLength: 2000),
  };
}

/// Só depois de [validateChannel] sem erros.
ChannelInput channelInputOf(ChannelValues values) => (
  name: values.name,
  commission: decimalOf(values.commission)!,
  tax: decimalOf(values.tax)!,
  fixedFee: decimalOf(values.fee)!,
  fixedFeeBasis: values.basis,
  targetMargin: decimalOf(values.margin)!,
  packagingCost: decimalOf(values.packaging)!,
  notes: values.notes.isEmpty ? null : values.notes,
);
