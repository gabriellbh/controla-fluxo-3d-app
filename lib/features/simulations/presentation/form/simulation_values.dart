/// O que está nos campos, **como digitado**, e a leitura disso para o cálculo.
library;

import 'package:flutter/foundation.dart';

import '../../../../core/decimal.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../../../shared/format/formats.dart';
import '../../../channels/domain/channel.dart';
import '../../../pricing/domain/pricing.dart';
import '../../domain/saved_values.dart';
import '../../domain/simulation.dart';

typedef MaterialValues = ({
  int? savedLine,
  String? materialTypeId,
  String? rollId,
  String weight,
});

typedef DurationValues = ({String hours, String minutes});

const MaterialValues emptyMaterial = (
  savedLine: null,
  materialTypeId: null,
  rollId: null,
  weight: '',
);

const DurationValues _noTime = (hours: '0', minutes: '0');

/// Marca o argumento não passado em [SimulationValues.copyWith].
const _keep = Object();

@immutable
final class SimulationValues {
  const SimulationValues({
    this.name = '',
    this.description = '',
    this.notes = '',
    this.printerId,
    this.pieces = '1',
    this.printTime = (hours: '', minutes: ''),
    this.materials = const [emptyMaterial],
    this.averagePower,
    this.preparation = _noTime,
    this.finishing = _noTime,
    this.assembly = _noTime,
    this.failureRate,
    this.packaging,
    this.extraCosts = '0,00',
    this.extraCostsDescription = '',
    this.channelId,
    this.commission,
    this.tax,
    this.fixedFee,
    this.fixedFeeBasis,
    this.unitsPerOrder = '1',
    this.priceMode = PriceMode.margin,
    this.margin,
    this.markup = '',
    this.saved,
  });

  /// Do registro salvo aos textos: campo ajustado vira texto; os outros
  /// seguem a camada salva (RN-009-01 a 03).
  factory SimulationValues.fromSaved(Simulation simulation) {
    final details = simulation.snapshot.details;
    final costing = simulation.snapshot.costing;
    final saved = savedValuesOf(costing);
    String text(Decimal? value) =>
        value == null ? '' : formatFieldNumber(value, 2);
    DurationValues time(int minutes) =>
        (hours: '${minutes ~/ 60}', minutes: '${minutes % 60}');
    Adjustment<String>? own(AdjustedField field, Decimal? value) =>
        costing.adjustedFields.contains(field) ? Adjustment(text(value)) : null;
    return SimulationValues(
      name: details.name,
      description: details.description ?? '',
      notes: details.notes ?? '',
      printerId: costing.printerId,
      pieces: '${costing.pieces}',
      printTime: time(costing.printMinutes),
      materials: [
        for (final (index, line) in costing.materials.indexed)
          (
            savedLine: index,
            materialTypeId: line.materialTypeId,
            rollId: line.rollId,
            weight: text(line.weight),
          ),
      ],
      averagePower: own(AdjustedField.averagePower, costing.averagePower),
      preparation: time(costing.preparationMinutes),
      finishing: time(costing.finishingMinutes),
      assembly: time(costing.assemblyMinutes),
      failureRate: own(AdjustedField.failureRate, costing.failureRate),
      packaging: own(AdjustedField.packaging, costing.packagingPerPiece),
      extraCosts: text(costing.extraCosts),
      extraCostsDescription: details.extraCostsDescription ?? '',
      channelId: costing.channelId,
      unitsPerOrder: '${costing.unitsPerOrder ?? 1}',
      priceMode: costing.priceMode,
      markup: text(costing.markup),
      saved: saved,
    )._withTerms(saved.channel.adjustments);
  }

  /// Os valores com que uma simulação nova abre.
  factory SimulationValues.from(SimulationDraft draft) => SimulationValues(
    printerId: draft.printerId,
    channelId: draft.channelId,
    materials: [
      for (final line in draft.materials)
        (
          savedLine: null,
          materialTypeId: line.materialTypeId,
          rollId: line.rollId,
          weight: '',
        ),
    ],
  );

  final String name;
  final String description;
  final String notes;
  final String? printerId;
  final String pieces;
  final DurationValues printTime;
  final List<MaterialValues> materials;

  /// Ajuste nulo segue a sugestão; presente, vale o texto, inclusive vazio.
  final Adjustment<String>? averagePower;
  final DurationValues preparation;
  final DurationValues finishing;
  final DurationValues assembly;
  final Adjustment<String>? failureRate;
  final Adjustment<String>? packaging;
  final String extraCosts;
  final String extraCostsDescription;
  final String? channelId;
  final Adjustment<String>? commission;
  final Adjustment<String>? tax;
  final Adjustment<String>? fixedFee;
  final Adjustment<FixedFeeBasis>? fixedFeeBasis;
  final String unitsPerOrder;
  final PriceMode priceMode;
  final Adjustment<String>? margin;
  final String markup;

  /// Os valores salvos do registro aberto; nulo em uma simulação nova. Fazem
  /// parte dos valores: trocá-los é uma alteração.
  final SavedValues? saved;

  /// Há taxa ou margem informada só nesta simulação.
  bool get hasAdjustedTerms =>
      commission != null ||
      tax != null ||
      fixedFee != null ||
      fixedFeeBasis != null ||
      margin != null;

  /// Trocar de canal volta taxas e margem à sugestão (RN-008-08). Voltar ao
  /// canal salvo traz os ajustes dele (RN-009-03).
  SimulationValues withChannel(String? id) => copyWith(channelId: id)
      ._withTerms(saved?.channel.id == id ? saved?.channel.adjustments : null);

  SimulationValues _withTerms(ChannelAdjustments? terms) {
    Adjustment<String>? text(Adjustment<Decimal>? adjustment) {
      if (adjustment == null) return null;
      final value = adjustment.value;
      return Adjustment(value == null ? '' : formatFieldNumber(value, 2));
    }

    return copyWith(
      commission: text(terms?.commission),
      tax: text(terms?.tax),
      fixedFee: text(terms?.fixedFee),
      fixedFeeBasis: terms?.fixedFeeBasis,
      margin: text(terms?.margin),
    );
  }

  SimulationValues copyWith({
    String? name,
    String? description,
    String? notes,
    Object? printerId = _keep,
    String? pieces,
    DurationValues? printTime,
    List<MaterialValues>? materials,
    Object? averagePower = _keep,
    DurationValues? preparation,
    DurationValues? finishing,
    DurationValues? assembly,
    Object? failureRate = _keep,
    Object? packaging = _keep,
    String? extraCosts,
    String? extraCostsDescription,
    Object? channelId = _keep,
    Object? commission = _keep,
    Object? tax = _keep,
    Object? fixedFee = _keep,
    Object? fixedFeeBasis = _keep,
    String? unitsPerOrder,
    PriceMode? priceMode,
    Object? margin = _keep,
    String? markup,
    SavedValues? saved,
  }) {
    T pick<T>(Object? value, T current) =>
        identical(value, _keep) ? current : value as T;
    return SimulationValues(
      name: name ?? this.name,
      description: description ?? this.description,
      notes: notes ?? this.notes,
      printerId: pick(printerId, this.printerId),
      pieces: pieces ?? this.pieces,
      printTime: printTime ?? this.printTime,
      materials: materials ?? this.materials,
      averagePower: pick(averagePower, this.averagePower),
      preparation: preparation ?? this.preparation,
      finishing: finishing ?? this.finishing,
      assembly: assembly ?? this.assembly,
      failureRate: pick(failureRate, this.failureRate),
      packaging: pick(packaging, this.packaging),
      extraCosts: extraCosts ?? this.extraCosts,
      extraCostsDescription:
          extraCostsDescription ?? this.extraCostsDescription,
      channelId: pick(channelId, this.channelId),
      commission: pick(commission, this.commission),
      tax: pick(tax, this.tax),
      fixedFee: pick(fixedFee, this.fixedFee),
      fixedFeeBasis: pick(fixedFeeBasis, this.fixedFeeBasis),
      unitsPerOrder: unitsPerOrder ?? this.unitsPerOrder,
      priceMode: priceMode ?? this.priceMode,
      margin: pick(margin, this.margin),
      markup: markup ?? this.markup,
      saved: saved ?? this.saved,
    );
  }

  List<Object?> get _props => [
    name,
    description,
    notes,
    printerId,
    pieces,
    printTime,
    averagePower,
    preparation,
    finishing,
    assembly,
    failureRate,
    packaging,
    extraCosts,
    extraCostsDescription,
    channelId,
    commission,
    tax,
    fixedFee,
    fixedFeeBasis,
    unitsPerOrder,
    priceMode,
    margin,
    markup,
    saved,
  ];

  @override
  bool operator ==(Object other) =>
      other is SimulationValues &&
      listEquals(other._props, _props) &&
      listEquals(other.materials, materials);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(_props), Object.hashAll(materials));
}

final _maxMoney = Decimal('999999.99');
final _maxPercent = Decimal('99.99');
final _maxMarkup = Decimal('9999.99');
final _maxCount = Decimal('999999');
const _maxMinutes = 99999 * 60 + 59;

/// O rascunho que o cálculo entende e, por campo, o texto que ele não aceita.
/// Campo inválido chega ao cálculo como não informado.
({SimulationDraft draft, Map<String, String> errors}) readValues(
  SimulationValues values,
) {
  final errors = <String, String>{};

  Decimal? number(
    String field,
    String text, {
    required Decimal max,
    int decimals = 2,
    bool positive = false,
  }) {
    final parsed = parseDecimal(text, decimals: decimals);
    final error = decimalError(
      parsed,
      decimals: decimals,
      max: max,
      positive: positive,
    );
    if (error != null) errors[field] = error;
    return error == null ? (parsed as ParsedDecimal).value : null;
  }

  int? count(String field, String text) {
    final value = number(
      field,
      text,
      max: _maxCount,
      decimals: 0,
      positive: true,
    );
    return value == null ? null : int.parse(value.value);
  }

  int? duration(String field, DurationValues text, {bool positive = false}) {
    final read = readDuration(text.hours, text.minutes);
    final minutes = read.minutes;
    final error =
        read.error ??
        (minutes == null
            ? null
            : minutes > _maxMinutes
            ? 'Use até 99.999 h 59 min.'
            : positive && minutes == 0
            ? 'Informe um valor maior que zero.'
            : null);
    if (error != null) errors[field] = error;
    return error == null ? minutes : null;
  }

  Adjustment<Decimal>? adjusted(
    String field,
    Adjustment<String>? adjustment, {
    required Decimal max,
    bool positive = false,
  }) => adjustment == null
      ? null
      : Adjustment(
          number(field, adjustment.value ?? '', max: max, positive: positive),
        );

  final byMargin = values.priceMode == PriceMode.margin;
  final draft = SimulationDraft(
    printerId: values.printerId,
    pieces: count('pieces', values.pieces),
    printMinutes: duration('printTime', values.printTime, positive: true),
    materials: [
      for (final (index, line) in values.materials.indexed)
        (
          savedLine: line.savedLine,
          materialTypeId: line.materialTypeId,
          rollId: line.rollId,
          weight: number(
            'materials.$index.weight',
            line.weight,
            max: _maxMoney,
          ),
        ),
    ],
    averagePower: adjusted(
      'averagePower',
      values.averagePower,
      max: _maxMoney,
      positive: true,
    ),
    preparationMinutes: duration('preparation', values.preparation),
    finishingMinutes: duration('finishing', values.finishing),
    assemblyMinutes: duration('assembly', values.assembly),
    failureRate: adjusted('failureRate', values.failureRate, max: _maxPercent),
    packaging: adjusted('packaging', values.packaging, max: _maxMoney),
    extraCosts: number('extraCosts', values.extraCosts, max: _maxMoney),
    channelId: values.channelId,
    commission: adjusted('commission', values.commission, max: _maxPercent),
    tax: adjusted('tax', values.tax, max: _maxPercent),
    fixedFee: adjusted('fixedFee', values.fixedFee, max: _maxMoney),
    fixedFeeBasis: values.fixedFeeBasis,
    unitsPerOrder: count('unitsPerOrder', values.unitsPerOrder),
    priceMode: values.priceMode,
    margin: byMargin
        ? adjusted('margin', values.margin, max: _maxPercent)
        : values.margin == null
        ? null
        : Adjustment(parseDecimalValue(values.margin!.value)),
    markup: byMargin ? null : number('markup', values.markup, max: _maxMarkup),
  );
  return (draft: draft, errors: errors);
}

/// Sem mensagem: o campo do outro modo de preço não está na tela.
Decimal? parseDecimalValue(String? text) =>
    switch (parseDecimal(text ?? '', decimals: 2)) {
      ParsedDecimal(:final value) => value,
      ParseError() => null,
    };

/// Os textos, que o cálculo não confere.
Map<String, String> textErrors(SimulationValues values) => {
  'name': ?textError(values.name, required: true, maxLength: 150),
  'description': ?textError(values.description, maxLength: 2000),
  'notes': ?textError(values.notes, maxLength: 2000),
  'extraCostsDescription': ?textError(
    values.extraCostsDescription,
    maxLength: 200,
  ),
};

SimulationDetails detailsOf(SimulationValues values, SimulationStatus status) {
  String? optional(String text) => text.trim().isEmpty ? null : text.trim();
  return (
    name: values.name.trim(),
    description: optional(values.description),
    notes: optional(values.notes),
    extraCostsDescription: optional(values.extraCostsDescription),
    status: status,
  );
}
