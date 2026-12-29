/// Os textos e as linhas que o formulário edita.
library;

import 'package:flutter/widgets.dart';

import '../../../../core/decimal.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../domain/product.dart';
import 'product_values.dart';

class DurationControllers {
  final hours = TextEditingController();
  final minutes = TextEditingController();

  set value(int? total) {
    final (h, m) = durationTexts(total);
    hours.text = h;
    minutes.text = m;
  }

  Duration2 get read => (hours: hours.text, minutes: minutes.text);

  void dispose() {
    hours.dispose();
    minutes.dispose();
  }
}

class MaterialLine {
  MaterialLine({this.materialTypeId, this.rollId, Decimal? weight})
    : weight = DecimalFieldController(decimals: 2, value: weight);

  String? materialTypeId;
  String? rollId;
  final DecimalFieldController weight;

  MaterialValues get read =>
      (materialTypeId: materialTypeId, rollId: rollId, weight: weight.parsed);
}

/// A seção de dados técnicos aberta.
class TechnicalControllers {
  TechnicalControllers();

  String? printerId;
  final pieces = DecimalFieldController(decimals: 0);
  final printTime = DurationControllers();
  final preparation = DurationControllers()..value = 0;
  final finishing = DurationControllers()..value = 0;
  final assembly = DurationControllers()..value = 0;
  final failureRate = DecimalFieldController(decimals: 2);
  final extraCosts = DecimalFieldController(decimals: 2, value: Decimal('0'));
  final extraDescription = TextEditingController();
  final materials = <MaterialLine>[];

  /// Ao incluir a seção: uma peça, um material e a reserva das configurações.
  factory TechnicalControllers.blank({
    required String? printerId,
    required Decimal failureRate,
  }) {
    final technical = TechnicalControllers()
      ..printerId = printerId
      ..pieces.decimal = Decimal('1')
      ..failureRate.decimal = failureRate;
    technical.materials.add(MaterialLine());
    return technical;
  }

  factory TechnicalControllers.from(TechnicalData data) {
    final technical = TechnicalControllers()
      ..printerId = data.printerId
      ..pieces.decimal = Decimal('${data.pieces}')
      ..printTime.value = data.printMinutes
      ..preparation.value = data.preparationMinutes
      ..finishing.value = data.finishingMinutes
      ..assembly.value = data.assemblyMinutes
      ..failureRate.decimal = data.failureRate
      ..extraCosts.decimal = data.extraCosts
      ..extraDescription.text = data.extraCostsDescription ?? '';
    technical.materials.addAll([
      for (final line in data.materials)
        MaterialLine(
          materialTypeId: line.materialTypeId,
          rollId: line.rollId,
          weight: line.weight,
        ),
    ]);
    return technical;
  }

  TechnicalValues get read => TechnicalValues(
    printerId: printerId,
    pieces: pieces.parsed,
    printTime: printTime.read,
    preparation: preparation.read,
    finishing: finishing.read,
    assembly: assembly.read,
    failureRate: failureRate.parsed,
    extraCosts: extraCosts.parsed,
    extraDescription: extraDescription.text,
    materials: [for (final line in materials) line.read],
  );

  void dispose() {
    pieces.dispose();
    for (final duration in [printTime, preparation, finishing, assembly]) {
      duration.dispose();
    }
    failureRate.dispose();
    extraCosts.dispose();
    extraDescription.dispose();
    for (final line in materials) {
      line.weight.dispose();
    }
  }
}
