/// Mede o motor de cálculo em aparelho (CA-M007-05): uma simulação mais a
/// comparação de 20 canais, cada um com a sua embalagem. Só vale em profile:
///
///     flutter run --profile --flavor dev -t tool/pricing_benchmark.dart
library;

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/features/channels/domain/channel.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/batch_cost.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/price.dart';
import 'package:controla_fluxo_3d/features/pricing/domain/pricing.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

const _warmup = 50;
const _runs = 200;
const _channels = 20;

Decimal _d(String value) => Decimal(value);

BatchInput _batch(Decimal packaging) => BatchInput(
  pieces: 7,
  printMinutes: 331,
  materials: [
    for (var i = 1; i <= 4; i++)
      (weight: _d('${i}7.33'), costPerKg: _d('1${i}9.99')),
  ],
  averagePower: _d('83.5'),
  energyTariff: _d('0.956789'),
  printerPrice: _d('2399.90'),
  printerLifespanHours: _d('6000'),
  maintenanceCostPerHour: _d('0.2167'),
  preparationMinutes: 10,
  finishingMinutes: 15,
  assemblyMinutes: 5,
  laborCostPerHour: _d('31.70'),
  failureRate: _d('7.50'),
  packagingPerPiece: packaging,
  extraCosts: _d('2.35'),
);

T _value<T, F>(PricingResult<T, F> result) => switch (result) {
  PricingOk(:final value) => value,
  PricingFailed(:final issues) => throw StateError('$issues'),
};

/// Devolve o preço sugerido somado em texto, para o trabalho não ser descartado.
int _work() {
  var checksum = 0;
  for (var channel = 0; channel <= _channels; channel++) {
    final cost = _value(calculateBatchCost(_batch(_d('1.${channel + 10}'))));
    final quote = _value(
      quotePrice(
        cost.unitCost,
        SaleTerms(
          commission: _d('14.50'),
          tax: _d('6.25'),
          fixedFee: _d('4.00'),
          fixedFeeBasis: FixedFeeBasis.perOrder,
          unitsPerOrder: 3,
          priceMode: PriceMode.margin,
          markup: null,
          margin: _d('${10 + channel}.50'),
        ),
      ),
    );
    checksum += quote.suggested.price.value.length;
  }
  return checksum;
}

String _measure() {
  for (var i = 0; i < _warmup; i++) {
    _work();
  }
  final times = <int>[];
  var checksum = 0;
  for (var i = 0; i < _runs; i++) {
    final watch = Stopwatch()..start();
    checksum += _work();
    times.add(watch.elapsedMicroseconds);
  }
  times.sort();
  return 'PRICING_BENCHMARK profile=$kProfileMode runs=$_runs '
      'median_us=${times[_runs ~/ 2]} p95_us=${times[_runs * 95 ~/ 100]} '
      'max_us=${times.last} checksum=$checksum';
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final report = _measure();
  debugPrint(report);
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: Text(report)),
    ),
  );
}
