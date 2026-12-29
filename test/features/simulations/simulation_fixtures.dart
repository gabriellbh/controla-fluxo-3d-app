// Cadastros e rascunho do exemplo de referência da 007 §7, como os do web.
import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/materials/domain/material_type.dart';
import 'package:controla_fluxo_3d/features/materials/domain/roll.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:controla_fluxo_3d/features/printers/domain/printer.dart';
import 'package:controla_fluxo_3d/features/settings/domain/settings.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';

Decimal d(String value) => Decimal(value);

Decimal? _d(String? value) => value == null ? null : d(value);

/// Marca o argumento não passado: `null` é um valor.
const _keep = Object();

T _or<T>(Object? value, T fallback) =>
    identical(value, _keep) ? fallback : value as T;

PrinterOption printer({
  String id = 'a1',
  String? purchasePrice = '2400.00',
  int? lifespanHours = 6000,
  String? defaultPower = '80.00',
  String? maintenance,
  List<MaterialPower> materialPowers = const [],
  bool isDefault = true,
}) => PrinterOption(
  id: id,
  name: 'A1 Mini',
  isDefault: isDefault,
  purchasePrice: _d(purchasePrice),
  lifespanHours: lifespanHours,
  defaultPower: _d(defaultPower),
  maintenanceCostPerHour: _d(maintenance),
  materialPowers: materialPowers,
);

MaterialTypeSummary type({
  String id = 'pla',
  String name = 'PLA',
  String? defaultCostPerKg = '110.000000',
}) => MaterialTypeSummary(
  id: id,
  name: name,
  defaultCostPerKg: _d(defaultCostPerKg),
);

/// O tipo do exemplo com outro `id`.
MaterialTypeSummary typeSummary(String id) => type(id: id);

RollOption roll({
  String id = 'r1',
  String materialTypeId = 'pla',
  String purchasePrice = '90.00',
}) => RollOption(
  id: id,
  materialTypeId: materialTypeId,
  materialName: 'PLA',
  brand: 'Voolt',
  color: 'Preto',
  cost: (
    netWeight: d('750.00'),
    purchasePrice: d(purchasePrice),
    shippingCost: d('10.00'),
  ),
);

ChannelSummary channel({
  String id = 'shopee',
  String name = 'Shopee',
  String? commission = '14.00',
  String? tax = '6.00',
  String? fixedFee = '4.00',
  FixedFeeBasis? fixedFeeBasis = FixedFeeBasis.perUnit,
  String? targetMargin = '30.00',
  String? packagingCost = '1.50',
  bool isConfigured = true,
  bool isDefault = true,
}) => ChannelSummary(
  id: id,
  name: name,
  commission: _d(commission),
  tax: _d(tax),
  fixedFee: _d(fixedFee),
  fixedFeeBasis: fixedFeeBasis,
  targetMargin: _d(targetMargin),
  packagingCost: _d(packagingCost),
  isConfigured: isConfigured,
  isDefault: isDefault,
  isArchived: false,
);

ChannelSummary unconfigured() => channel(
  id: 'other',
  name: 'Outros',
  commission: null,
  tax: null,
  fixedFee: null,
  fixedFeeBasis: null,
  targetMargin: null,
  packagingCost: null,
  isConfigured: false,
  isDefault: false,
);

Settings settings({
  String? tariff = '0.950000',
  String? maintenance = '0.20',
  String? labor = '30.00',
}) => Settings(
  info: const RecordInfo(
    id: 's',
    version: 1,
    createdAt: '2026-12-24T00:00:00Z',
    updatedAt: '2026-12-24T00:00:00Z',
  ),
  energy: (tariff: _d(tariff), updatedOn: null, notes: null),
  maintenance: (
    mode: MaintenanceMode.direct,
    costPerHour: _d(maintenance),
    monthlyBudget: null,
    monthlyHours: null,
  ),
  labor: (costPerHour: _d(labor)),
  production: (failureRate: d('5.00')),
);

SimulationSources sources({
  List<PrinterOption>? printers,
  List<MaterialTypeSummary>? materialTypes,
  List<RollOption> rolls = const [],
  List<ChannelSummary>? channels,
  Settings? parameters,
}) => SimulationSources(
  printers: printers ?? [printer()],
  materialTypes: materialTypes ?? [type()],
  rolls: rolls,
  channels: channels ?? [channel()],
  settings: parameters ?? settings(),
);

MaterialDraft row({
  String? materialTypeId = 'pla',
  String? rollId,
  String? weight = '120.00',
  int? savedLine,
}) => (
  savedLine: savedLine,
  materialTypeId: materialTypeId,
  rollId: rollId,
  weight: _d(weight),
);

SimulationDraft draft({
  Object? printerId = _keep,
  Object? pieces = _keep,
  Object? printMinutes = _keep,
  List<MaterialDraft>? materials,
  Adjustment<Decimal>? averagePower,
  Object? preparationMinutes = _keep,
  Object? finishingMinutes = _keep,
  Object? assemblyMinutes = _keep,
  Adjustment<Decimal>? failureRate,
  Adjustment<Decimal>? packaging,
  Object? extraCosts = _keep,
  Object? channelId = _keep,
  Adjustment<Decimal>? commission,
  Adjustment<Decimal>? tax,
  Adjustment<Decimal>? fixedFee,
  Adjustment<FixedFeeBasis>? fixedFeeBasis,
  Object? unitsPerOrder = _keep,
  PriceMode priceMode = PriceMode.margin,
  Adjustment<Decimal>? margin,
  String? markup,
}) => SimulationDraft(
  printerId: _or<String?>(printerId, 'a1'),
  pieces: _or<int?>(pieces, 4),
  printMinutes: _or<int?>(printMinutes, 330),
  materials: materials ?? [row()],
  averagePower: averagePower,
  preparationMinutes: _or<int?>(preparationMinutes, 10),
  finishingMinutes: _or<int?>(finishingMinutes, 10),
  assemblyMinutes: _or<int?>(assemblyMinutes, 10),
  failureRate: failureRate,
  packaging: packaging,
  extraCosts: _or<Decimal?>(extraCosts, d('2.00')),
  channelId: _or<String?>(channelId, 'shopee'),
  commission: commission,
  tax: tax,
  fixedFee: fixedFee,
  fixedFeeBasis: fixedFeeBasis,
  unitsPerOrder: _or<int?>(unitsPerOrder, 1),
  priceMode: priceMode,
  margin: margin,
  markup: _d(markup),
);

Adjustment<Decimal> adjusted(String? value) => Adjustment(_d(value));

/// `campo:motivo`, em ordem alfabética, como nos testes do web.
List<String> pending(Iterable<SimulationIssue> issues) => [
  for (final issue in issues)
    switch (issue) {
      CalculationIssue(:final field, :final reason) =>
        '${switch (field) {
          MaterialWeight(:final index) => 'materials.$index.weight',
          MaterialCostPerKg(:final index) => 'materials.$index.costPerKg',
          final Enum value => value.name,
        }}:${reason.name}',
      SourceIssue(:final field, :final unavailable) =>
        '${switch (field) {
          PrinterSource() => 'printer',
          ChannelSource() => 'channel',
          MaterialTypeSource(:final index) => 'materials.$index.type',
          MaterialRollSource(:final index) => 'materials.$index.roll',
        }}:${unavailable ? 'unavailable' : 'missing'}',
    },
]..sort();

/// O retrato salvo por um aplicativo com regras mais novas.
CostingSnapshot newerRules(CostingSnapshot value) => CostingSnapshot(
  printerId: value.printerId,
  printerName: value.printerName,
  pieces: value.pieces,
  printMinutes: value.printMinutes,
  averagePower: value.averagePower,
  energyTariff: value.energyTariff,
  printerPrice: value.printerPrice,
  printerLifespanHours: value.printerLifespanHours,
  maintenanceCostPerHour: value.maintenanceCostPerHour,
  maintenanceSource: value.maintenanceSource,
  preparationMinutes: value.preparationMinutes,
  finishingMinutes: value.finishingMinutes,
  assemblyMinutes: value.assemblyMinutes,
  laborCostPerHour: value.laborCostPerHour,
  failureRate: value.failureRate,
  packagingPerPiece: value.packagingPerPiece,
  extraCosts: value.extraCosts,
  channelId: value.channelId,
  channelName: value.channelName,
  commission: value.commission,
  tax: value.tax,
  fixedFee: value.fixedFee,
  fixedFeeBasis: value.fixedFeeBasis,
  unitsPerOrder: value.unitsPerOrder,
  priceMode: value.priceMode,
  margin: value.margin,
  markup: value.markup,
  totalWeight: value.totalWeight,
  cost: value.cost,
  quote: value.quote,
  rulesVersion: value.rulesVersion + 1,
  adjustedFields: value.adjustedFields,
  materials: value.materials,
);
