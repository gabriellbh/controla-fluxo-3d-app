import 'package:flutter/material.dart';

import '../../../../core/decimal.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../domain/simulation.dart';
import 'form_view.dart';
import 'simulation_values.dart';

/// Campo que começa na sugestão e pode ser ajustado só nesta simulação
/// (RF-M008-04).
class AdjustableField extends StatelessWidget {
  const AdjustableField({
    required this.view,
    required this.field,
    required this.label,
    required this.adjustment,
    required this.suggestion,
    required this.format,
    required this.origin,
    required this.apply,
    this.prefix,
    this.unit,
    super.key,
  });

  final FormView view;
  final String field;
  final String label;
  final Adjustment<String>? adjustment;
  final Decimal? suggestion;
  final String Function(Decimal value) format;

  /// De onde vem a sugestão, como "Do canal Shopee".
  final String origin;
  final SimulationValues Function(Adjustment<String>? value) apply;
  final String? prefix;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final suggested = suggestion;
    final adjusted = adjustment != null && suggested != null;
    return DecimalField(
      label: label,
      prefix: prefix,
      unit: unit,
      controller: view.number(field),
      focusNode: view.focusOf(field),
      error: view.errorFor(field),
      origin: suggested == null ? 'Informado nesta simulação' : origin,
      suggested: adjusted ? format(suggested) : null,
      onReset: adjusted
          ? () => view.cubit.change(apply(null), field: field)
          : null,
      onChanged: (text) => view.typed(field, text, apply(Adjustment(text))),
    );
  }
}
