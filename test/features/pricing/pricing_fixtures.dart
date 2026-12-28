import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';

Decimal d(String value) => Decimal(value);

/// Para os campos opcionais, onde `null` é "não informado".
Decimal? dn(Object? value) => value == null ? null : d(value as String);

MaterialInput material(String? weight, String? costPerKg) =>
    (weight: dn(weight), costPerKg: dn(costPerKg));

/// Lote do exemplo da spec 007 do web §7. Passar `null` apaga o campo.
BatchInput batch({
  Object? pieces = 4,
  Object? printMinutes = 330,
  List<MaterialInput>? materials,
  Object? averagePower = '80',
  Object? energyTariff = '0.95',
  Object? printerPrice = '2400',
  Object? printerLifespanHours = '6000',
  Object? maintenanceCostPerHour = '0.20',
  Object? preparationMinutes = 10,
  Object? finishingMinutes = 10,
  Object? assemblyMinutes = 10,
  Object? laborCostPerHour = '30',
  Object? failureRate = '5',
  Object? packagingPerPiece = '1.50',
  Object? extraCosts = '2',
}) => BatchInput(
  pieces: pieces as int?,
  printMinutes: printMinutes as int?,
  materials: materials ?? [material('120', '110')],
  averagePower: dn(averagePower),
  energyTariff: dn(energyTariff),
  printerPrice: dn(printerPrice),
  printerLifespanHours: dn(printerLifespanHours),
  maintenanceCostPerHour: dn(maintenanceCostPerHour),
  preparationMinutes: preparationMinutes as int?,
  finishingMinutes: finishingMinutes as int?,
  assemblyMinutes: assemblyMinutes as int?,
  laborCostPerHour: dn(laborCostPerHour),
  failureRate: dn(failureRate),
  packagingPerPiece: dn(packagingPerPiece),
  extraCosts: dn(extraCosts),
);

List<PricingIssue<F>> issuesOf<T, F>(PricingResult<T, F> result) =>
    switch (result) {
      PricingOk() => const [],
      PricingFailed(:final issues) => issues,
    };

T valueOf<T, F>(PricingResult<T, F> result) => switch (result) {
  PricingOk(:final value) => value,
  PricingFailed(:final issues) => throw StateError('$issues'),
};
