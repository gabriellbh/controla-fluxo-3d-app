/// Os valores salvos como uma camada sobre os cadastros atuais, antes do mesmo
/// cálculo: valor presente na camada vence; nulo usa o cadastro. Porte de
/// `savedValues.ts` do web.
library;

import '../../../core/decimal.dart';
import '../../channels/domain/channel.dart';
import '../../printers/domain/printer.dart';
import '../../settings/domain/settings.dart';
import '../../settings/domain/settings_rules.dart';
import 'simulation.dart';

/// Os ajustes com que a simulação foi salva.
typedef ChannelAdjustments = ({
  Adjustment<Decimal>? commission,
  Adjustment<Decimal>? tax,
  Adjustment<Decimal>? fixedFee,
  Adjustment<FixedFeeBasis>? fixedFeeBasis,
  Adjustment<Decimal>? margin,
});

final class SavedValues {
  const SavedValues({
    required this.printer,
    required this.typeIds,
    required this.lines,
    required this.channel,
    required this.tariff,
    required this.laborCostPerHour,
    required this.failureRate,
    required this.generalMaintenance,
  });

  final ({
    String id,

    /// Nulo usa o nome atual.
    String? name,
    Decimal? purchasePrice,
    int? lifespanHours,

    /// A manutenção própria dela; nulo se a salva era a geral.
    Decimal? ownMaintenance,
    Decimal? power,
  })
  printer;

  /// Os tipos da simulação salva: com outro conjunto, a potência salva não vale.
  final Set<String> typeIds;
  final List<SavedLine> lines;
  final ({
    String id,
    String? name,
    ChannelAdjustments adjustments,
    Decimal? packaging,
    Decimal? commission,
    Decimal? tax,
    Decimal? fixedFee,
    FixedFeeBasis? fixedFeeBasis,
    Decimal? margin,
  })
  channel;
  final Decimal? tariff;
  final Decimal? laborCostPerHour;
  final Decimal? failureRate;
  final Decimal? generalMaintenance;
}

SavedValues savedValuesOf(CostingSnapshot costing) {
  bool adjusted(AdjustedField field) => costing.adjustedFields.contains(field);
  T? unless<T>(AdjustedField field, T? value) => adjusted(field) ? null : value;
  Adjustment<T>? kept<T>(AdjustedField field, T? value) =>
      adjusted(field) ? Adjustment(value) : null;
  final workMinutes =
      costing.preparationMinutes +
      costing.finishingMinutes +
      costing.assemblyMinutes;
  final byPrinter = costing.maintenanceSource == MaintenanceSource.printer;

  return SavedValues(
    printer: (
      id: costing.printerId,
      name: costing.printerName,
      purchasePrice: costing.printerPrice,
      lifespanHours: costing.printerLifespanHours,
      ownMaintenance: byPrinter ? costing.maintenanceCostPerHour : null,
      power: unless(AdjustedField.averagePower, costing.averagePower),
    ),
    typeIds: {for (final line in costing.materials) line.materialTypeId},
    lines: [
      for (final line in costing.materials)
        (
          materialTypeId: line.materialTypeId,
          materialName: line.materialName,
          rollId: line.rollId,
          rollLabel: line.rollLabel,
          costPerKg: line.costPerKg,
        ),
    ],
    channel: (
      id: costing.channelId,
      name: costing.channelName,
      adjustments: (
        commission: kept(AdjustedField.commission, costing.commission),
        tax: kept(AdjustedField.tax, costing.tax),
        fixedFee: kept(AdjustedField.fixedFee, costing.fixedFee),
        fixedFeeBasis: kept(AdjustedField.fixedFeeBasis, costing.fixedFeeBasis),
        margin: kept(AdjustedField.margin, costing.margin),
      ),
      packaging: unless(AdjustedField.packaging, costing.packagingPerPiece),
      commission: unless(AdjustedField.commission, costing.commission),
      tax: unless(AdjustedField.tax, costing.tax),
      fixedFee: unless(AdjustedField.fixedFee, costing.fixedFee),
      fixedFeeBasis: unless(AdjustedField.fixedFeeBasis, costing.fixedFeeBasis),
      margin: unless(AdjustedField.margin, costing.margin),
    ),
    tariff: costing.energyTariff,
    // Sem tempo de trabalho, o valor da hora não entrou na conta: não é um
    // valor salvo.
    laborCostPerHour: workMinutes > 0 ? costing.laborCostPerHour : null,
    failureRate: unless(AdjustedField.failureRate, costing.failureRate),
    generalMaintenance: byPrinter ? null : costing.maintenanceCostPerHour,
  );
}

Set<String> _typesOf(SimulationDraft draft) => {
  // Linha ainda sem tipo não conta.
  for (final line in draft.materials) ?line.materialTypeId,
};

bool _sameSet(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);

/// A impressora salva como item de escolha.
PrinterOption _savedPrinter(
  SimulationDraft draft,
  PrinterOption? current,
  SavedValues saved,
) {
  final printer = saved.printer;
  final sameTypes = _sameSet(_typesOf(draft), saved.typeIds);
  final useSaved = printer.power != null && (sameTypes || current == null);
  return PrinterOption(
    id: printer.id,
    name: printer.name ?? current!.name,
    isDefault: current?.isDefault ?? false,
    purchasePrice: printer.purchasePrice ?? current?.purchasePrice,
    lifespanHours: printer.lifespanHours ?? current?.lifespanHours,
    // Se a salva era a geral, a impressora não tinha a própria.
    maintenanceCostPerHour:
        printer.ownMaintenance ??
        (saved.generalMaintenance == null
            ? current?.maintenanceCostPerHour
            : null),
    defaultPower: useSaved ? printer.power : current?.defaultPower,
    materialPowers: useSaved ? const [] : current?.materialPowers ?? const [],
  );
}

ChannelSummary _savedChannel(ChannelSummary? current, SavedValues saved) {
  final channel = saved.channel;
  return ChannelSummary(
    id: channel.id,
    name: channel.name ?? current!.name,
    commission: channel.commission ?? current?.commission,
    tax: channel.tax ?? current?.tax,
    fixedFee: channel.fixedFee ?? current?.fixedFee,
    fixedFeeBasis: channel.fixedFeeBasis ?? current?.fixedFeeBasis,
    targetMargin: channel.margin ?? current?.targetMargin,
    packagingCost: channel.packaging ?? current?.packagingCost,
    isConfigured: true,
    isDefault: current?.isDefault ?? false,
    isArchived: current == null,
  );
}

/// Troca o item de mesmo `id`; o que não está mais disponível entra no fim.
/// Sem nome salvo não há o que mostrar: a camada não tem esse item.
List<T> _overlay<T>(
  List<T> items,
  String id,
  String? name,
  String Function(T item) idOf,
  T Function(T? item) build,
) {
  if (items.any((item) => idOf(item) == id)) {
    return [for (final item in items) idOf(item) == id ? build(item) : item];
  }
  return name == null ? items : [...items, build(null)];
}

Settings _savedSettings(Settings current, SavedValues saved) => Settings(
  info: current.info,
  energy: (
    tariff: saved.tariff ?? current.energy.tariff,
    updatedOn: current.energy.updatedOn,
    notes: current.energy.notes,
  ),
  maintenance: saved.generalMaintenance == null
      ? current.maintenance
      : (
          mode: MaintenanceMode.direct,
          costPerHour: saved.generalMaintenance,
          monthlyBudget: null,
          monthlyHours: null,
        ),
  labor: (costPerHour: saved.laborCostPerHour ?? current.labor.costPerHour),
  production: (
    failureRate: saved.failureRate ?? current.production.failureRate,
  ),
);

/// Os cadastros que o cálculo de um registro salvo usa.
EffectiveSources withSaved(
  SimulationDraft draft,
  SimulationSources current,
  SavedValues saved,
) {
  final printer = current.printers
      .where((item) => item.id == saved.printer.id)
      .firstOrNull;
  final channel = current.channels
      .where((item) => item.id == saved.channel.id)
      .firstOrNull;
  bool hasRoll(String id) => current.rolls.any((roll) => roll.id == id);
  final origins = [
    for (final line in draft.materials)
      switch (line.savedLine) {
        final int index when index < saved.lines.length => saved.lines[index],
        _ => null,
      },
  ];
  // A linha salva só vale enquanto o tipo e o rolo são os dela.
  final savedLines = [
    for (final (index, line) in draft.materials.indexed)
      origins[index]?.materialTypeId == line.materialTypeId &&
              origins[index]?.rollId == line.rollId
          ? origins[index]
          : null,
  ];

  return EffectiveSources(
    printers: _overlay(
      current.printers,
      saved.printer.id,
      saved.printer.name,
      (item) => item.id,
      (item) => _savedPrinter(draft, item, saved),
    ),
    materialTypes: current.materialTypes,
    rolls: current.rolls,
    channels: _overlay(
      current.channels,
      saved.channel.id,
      saved.channel.name,
      (item) => item.id,
      (item) => _savedChannel(item, saved),
    ),
    settings: _savedSettings(current.settings, saved),
    savedLines: savedLines,
    lineRolls: [
      for (final origin in origins)
        if (origin?.rollId case final id? when !hasRoll(id))
          (
            id: id,
            materialTypeId: origin!.materialTypeId,
            label: origin.rollLabel ?? '',
          )
        else
          null,
    ],
    archived: (
      printer: draft.printerId == saved.printer.id && printer == null,
      channel: draft.channelId == saved.channel.id && channel == null,
      lines: [
        for (final line in savedLines)
          line?.rollId != null && !hasRoll(line!.rollId!),
      ],
    ),
    powerToCheck:
        draft.printerId == saved.printer.id &&
        printer == null &&
        draft.averagePower == null &&
        saved.printer.power != null &&
        !_sameSet(_typesOf(draft), saved.typeIds),
  );
}
