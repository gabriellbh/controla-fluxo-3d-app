/// O que o formulário de produto guarda, as regras dos campos e o que vai para
/// a gravação. Porte de `values.ts`, `schema.ts` e `toInput.ts` do web.
library;

import 'package:flutter/foundation.dart';

import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../../materials/domain/roll_rules.dart';
import '../../../simulations/domain/simulation.dart';
import '../../domain/photo.dart';
import '../../domain/product.dart';

typedef Duration2 = ({String hours, String minutes});

typedef MaterialValues = ({
  String? materialTypeId,
  String? rollId,
  ParseResult weight,
});

@immutable
final class TechnicalValues {
  const TechnicalValues({
    required this.printerId,
    required this.pieces,
    required this.printTime,
    required this.preparation,
    required this.finishing,
    required this.assembly,
    required this.failureRate,
    required this.extraCosts,
    required this.extraDescription,
    required this.materials,
  });

  final String? printerId;
  final ParseResult pieces;
  final Duration2 printTime;
  final Duration2 preparation;
  final Duration2 finishing;
  final Duration2 assembly;
  final ParseResult failureRate;
  final ParseResult extraCosts;
  final String extraDescription;
  final List<MaterialValues> materials;

  @override
  bool operator ==(Object other) =>
      other is TechnicalValues &&
      other.printerId == printerId &&
      other.pieces == pieces &&
      other.printTime == printTime &&
      other.preparation == preparation &&
      other.finishing == finishing &&
      other.assembly == assembly &&
      other.failureRate == failureRate &&
      other.extraCosts == extraCosts &&
      other.extraDescription == extraDescription &&
      listEquals(other.materials, materials);

  @override
  int get hashCode => Object.hash(
    printerId,
    pieces,
    printTime,
    preparation,
    finishing,
    assembly,
    failureRate,
    extraCosts,
    extraDescription,
    Object.hashAll(materials),
  );
}

typedef ProductValues = ({
  String name,
  String sku,
  String description,
  String notes,
  CategoryRef? category,
  bool isActive,
  ParseResult unitCost,

  /// Canal e taxas; as unidades por pedido são as do campo.
  ProductFees? fees,
  ParseResult unitsPerOrder,
  ParseResult salePrice,
  TechnicalValues? technical,
  PhotoChange photo,
});

final _count = Decimal('999999');
final _money = Decimal('999999.99');
const _maxMinutes = 99999 * 60 + 59;

/// Os erros por campo, na ordem da tela. [withCost] no cadastro; [composed] é o
/// produto com composição, sem dados técnicos editáveis.
Map<String, String> validateProduct(
  ProductValues values, {
  required bool withCost,
  required bool composed,
}) {
  final errors = <String, String>{};
  void add(String field, String? message) {
    if (message != null) errors[field] = message;
  }

  add('name', textError(values.name, required: true, maxLength: 150));
  add('sku', textError(values.sku, maxLength: 50));
  if (withCost) {
    add(
      'unitCost',
      decimalError(
        values.unitCost,
        decimals: 6,
        required: true,
        max: Decimal('999999999.999999'),
      ),
    );
  }
  add('channel', values.fees == null ? 'Escolha o canal.' : null);
  add(
    'units',
    decimalError(
      values.unitsPerOrder,
      decimals: 0,
      positive: true,
      max: _count,
    ),
  );
  add(
    'salePrice',
    decimalError(
      values.salePrice,
      decimals: 2,
      required: true,
      positive: true,
      max: Decimal('999999999.99'),
    ),
  );
  final technical = values.technical;
  if (technical != null && !composed) _technicalErrors(technical, add);
  add('description', textError(values.description, maxLength: 2000));
  add('notes', textError(values.notes, maxLength: 2000));
  return errors;
}

void _technicalErrors(
  TechnicalValues values,
  void Function(String field, String? message) add,
) {
  add('printer', values.printerId == null ? 'Escolha a impressora.' : null);
  add(
    'pieces',
    decimalError(
      values.pieces,
      decimals: 0,
      required: true,
      positive: true,
      max: _count,
    ),
  );
  void duration(String field, Duration2 value, {bool positive = false}) {
    final read = readDuration(value.hours, value.minutes, required: positive);
    final minutes = read.minutes;
    add(
      field,
      read.error ??
          (minutes == null
              ? null
              : minutes > _maxMinutes
              ? 'Use até 99.999 h 59 min.'
              : positive && minutes == 0
              ? 'Informe um valor maior que zero.'
              : null),
    );
  }

  duration('printTime', values.printTime, positive: true);
  duration('preparation', values.preparation);
  duration('finishing', values.finishing);
  duration('assembly', values.assembly);
  var positive = false;
  var complete = true;
  for (final (index, line) in values.materials.indexed) {
    add(
      'materials.$index.type',
      line.materialTypeId == null ? 'Escolha o material.' : null,
    );
    final error = decimalError(
      line.weight,
      decimals: 2,
      required: true,
      max: _money,
    );
    add('materials.$index.weight', error);
    final weight = _value(line.weight);
    if (error != null || weight == null) {
      complete = false;
    } else if (compareDecimals(weight, Decimal('0')) > 0) {
      positive = true;
    }
  }
  if (complete && !positive) {
    add('materials.0.weight', 'A soma dos pesos deve ser maior que zero.');
  }
  add(
    'failureRate',
    decimalError(
      values.failureRate,
      decimals: 2,
      required: true,
      max: Decimal('99.99'),
    ),
  );
  add('extraCosts', decimalError(values.extraCosts, decimals: 2, max: _money));
  add('extraDescription', textError(values.extraDescription, maxLength: 200));
}

Decimal? _value(ParseResult result) => switch (result) {
  ParsedDecimal(:final value) => value,
  ParseError() => null,
};

int? _integer(ParseResult result) => switch (_value(result)) {
  final value? => int.parse(value.value.split('.').first),
  null => null,
};

int _minutes(Duration2 value) =>
    readDuration(value.hours, value.minutes).minutes ?? 0;

String? _optional(String text) {
  final value = text.trim();
  return value.isEmpty ? null : value;
}

/// Os nomes gravados: o do cadastro atual ou, se arquivado, o já salvo.
TechnicalData _toTechnical(
  TechnicalValues values,
  SimulationSources sources,
  TechnicalData? saved,
) {
  final printer = sources.printers
      .where((item) => item.id == values.printerId)
      .firstOrNull;
  return TechnicalData(
    printerId: values.printerId!,
    printerName: printer?.name ?? saved!.printerName,
    pieces: _integer(values.pieces)!,
    printMinutes: _minutes(values.printTime),
    preparationMinutes: _minutes(values.preparation),
    finishingMinutes: _minutes(values.finishing),
    assemblyMinutes: _minutes(values.assembly),
    failureRate: _value(values.failureRate)!,
    extraCosts: _value(values.extraCosts) ?? Decimal('0'),
    extraCostsDescription: _optional(values.extraDescription),
    materials: [
      for (final line in values.materials)
        (
          materialTypeId: line.materialTypeId!,
          materialName:
              sources.materialTypes
                  .where((type) => type.id == line.materialTypeId)
                  .firstOrNull
                  ?.name ??
              saved!.materials
                  .firstWhere((m) => m.materialTypeId == line.materialTypeId)
                  .materialName,
          rollId: line.rollId,
          rollLabel: line.rollId == null
              ? null
              : savedOrCurrentRollLabel(line.rollId!, sources, saved),
          weight: _value(line.weight)!,
          costPerKg: null,
        ),
    ],
  );
}

String savedOrCurrentRollLabel(
  String id,
  SimulationSources sources,
  TechnicalData? saved,
) {
  final roll = sources.rolls.where((item) => item.id == id).firstOrNull;
  return roll != null
      ? rollLabel(
          materialName: roll.materialName,
          brand: roll.brand,
          color: roll.color,
        )
      : saved!.materials.firstWhere((m) => m.rollId == id).rollLabel!;
}

ProductDetails detailsOf(ProductValues values, {String? photoId}) => (
  name: values.name.trim(),
  sku: _optional(values.sku),
  description: _optional(values.description),
  notes: _optional(values.notes),
  categoryId: values.category?.id,
  isActive: values.isActive,
  photoId: photoId,
  salePrice: _value(values.salePrice)!,
);

/// [seed] é o registro de partida: o editado, o copiado ou nenhum. Só chamar
/// com os valores já validados.
ProductInput toProductInput(
  ProductValues values,
  SimulationSources sources,
  ProductSeed? seed, {
  required bool withCost,
  String? photoId,
}) {
  final composed = seed?.costing != null;
  final fees = values.fees!;
  final technical = values.technical;
  return (
    details: detailsOf(values, photoId: photoId),
    simulationId: seed?.simulation?.id,
    costOrigin: seed?.costOrigin ?? CostOrigin.manual,
    // Sem digitação, o salvo, com todos os dígitos.
    unitCost: withCost ? _value(values.unitCost)! : seed!.unitCost,
    suggestedPrice: seed?.suggestedPrice,
    fees: (
      channelId: fees.channelId,
      channelName: fees.channelName,
      commission: fees.commission,
      tax: fees.tax,
      fixedFee: fees.fixedFee,
      fixedFeeBasis: fees.fixedFeeBasis,
      unitsPerOrder: fees.fixedFeeBasis == .perOrder
          ? _integer(values.unitsPerOrder)
          : null,
    ),
    // Com composição, o banco mantém os dados técnicos e o custo.
    technical: composed
        ? seed!.technical
        : technical == null
        ? null
        : _toTechnical(technical, sources, seed?.technical),
    costing: seed?.costing,
  );
}
