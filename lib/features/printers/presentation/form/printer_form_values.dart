/// Os valores lidos do formulário da impressora e a validação.
library;

import 'package:flutter/foundation.dart';

import '../../../../core/decimal.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../domain/printer.dart';
import '../../domain/printer_rules.dart';

const _empty = ParsedDecimal(null);
final _maxPrice = Decimal('9999999999.99');
final _maxHours = Decimal('999999');
final _maxPower = Decimal('999999.99');
final _maxMaintenance = Decimal('999999.9999');

const maxPowerMessage =
    'A potência máxima deve ser maior ou igual às potências médias.';

/// Chave do campo da potência de um material.
String powerField(String materialTypeId) => 'power:$materialTypeId';

@immutable
final class PrinterValues {
  const PrinterValues({
    this.name = '',
    this.manufacturer = '',
    this.model = '',
    this.price = _empty,
    this.lifespan = _empty,
    this.power = _empty,
    this.maxPower = _empty,
    this.standby = _empty,
    this.maintenance = _empty,
    this.notes = '',
    this.materials = const {},
  });

  factory PrinterValues.of(Printer printer) => PrinterValues(
    name: printer.name,
    manufacturer: printer.manufacturer ?? '',
    model: printer.model ?? '',
    price: ParsedDecimal(printer.purchasePrice),
    lifespan: ParsedDecimal(
      printer.lifespanHours == null
          ? null
          : Decimal('${printer.lifespanHours}'),
    ),
    power: ParsedDecimal(printer.defaultPower),
    maxPower: ParsedDecimal(printer.maxPower),
    standby: ParsedDecimal(printer.standbyPower),
    maintenance: ParsedDecimal(printer.maintenanceCostPerHour),
    notes: printer.notes ?? '',
    materials: {
      for (final item in printer.materialPowers)
        item.materialTypeId: ParsedDecimal(item.power),
    },
  );

  final String name;
  final String manufacturer;
  final String model;
  final ParseResult price;
  final ParseResult lifespan;
  final ParseResult power;
  final ParseResult maxPower;
  final ParseResult standby;
  final ParseResult maintenance;
  final String notes;

  /// Só os materiais preenchidos, por tipo.
  final Map<String, ParseResult> materials;

  List<Object> get _fields => [
    name,
    manufacturer,
    model,
    price,
    lifespan,
    power,
    maxPower,
    standby,
    maintenance,
    notes,
  ];

  @override
  bool operator ==(Object other) =>
      other is PrinterValues &&
      listEquals(other._fields, _fields) &&
      mapEquals(other.materials, materials);

  @override
  int get hashCode => Object.hashAll(_fields);
}

Decimal? decimalOf(ParseResult result) =>
    result is ParsedDecimal ? result.value : null;

int? hoursOf(ParseResult result) {
  final value = decimalOf(result);
  return value == null ? null : int.parse(value.value);
}

/// A máxima contra todas as médias, padrão e por material.
String? maxPowerError(PrinterValues v) =>
    isMaxPowerValid(decimalOf(v.maxPower), [
      decimalOf(v.power),
      ...v.materials.values.map(decimalOf),
    ])
    ? null
    : maxPowerMessage;

String? _power(ParseResult value) =>
    decimalError(value, decimals: 2, positive: true, max: _maxPower);

/// Na ordem da tela, para o foco ir ao primeiro erro.
Map<String, String> validatePrinter(
  PrinterValues v, {
  required List<String> typeIds,
}) => {
  'name': ?textError(v.name, required: true, maxLength: 100),
  'manufacturer': ?textError(v.manufacturer, maxLength: 100),
  'model': ?textError(v.model, maxLength: 100),
  'price': ?decimalError(v.price, decimals: 2, max: _maxPrice),
  'lifespan': ?decimalError(
    v.lifespan,
    decimals: 0,
    positive: true,
    max: _maxHours,
  ),
  'power': ?_power(v.power),
  'maxPower': ?(_power(v.maxPower) ?? maxPowerError(v)),
  for (final id in typeIds) powerField(id): ?_power(v.materials[id] ?? _empty),
  'standby': ?decimalError(v.standby, decimals: 2, max: _maxPower),
  'maintenance': ?decimalError(
    v.maintenance,
    decimals: 4,
    max: _maxMaintenance,
  ),
  'notes': ?textError(v.notes, maxLength: 2000),
};

String? _text(String value) => value.isEmpty ? null : value;

/// Só depois de validado.
PrinterInput printerInputOf(PrinterValues v) => (
  name: v.name,
  manufacturer: _text(v.manufacturer),
  model: _text(v.model),
  purchasePrice: decimalOf(v.price),
  lifespanHours: hoursOf(v.lifespan),
  defaultPower: decimalOf(v.power),
  maxPower: decimalOf(v.maxPower),
  standbyPower: decimalOf(v.standby),
  maintenanceCostPerHour: decimalOf(v.maintenance),
  notes: _text(v.notes),
  materialPowers: [
    for (final MapEntry(key: id, value: parsed) in v.materials.entries)
      (materialTypeId: id, power: decimalOf(parsed)!),
  ],
);
