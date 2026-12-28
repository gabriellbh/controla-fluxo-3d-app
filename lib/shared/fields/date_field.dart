import 'package:flutter/material.dart';

import '../../core/sao_paulo.dart';
import '../components/cf_field.dart';
import '../format/formats.dart';

/// Data sem hora, como `2026-12-23`, escolhida no calendário (RF-M003-16).
class DateField extends StatelessWidget {
  const DateField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.optional = false,
    bool? clearable,
    this.first = '2000-01-01',
    this.last = '2100-12-31',
    this.error,
    this.help,
    super.key,
  }) : clearable = clearable ?? optional;

  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool optional;

  /// Campo que pode ser limpo sem se anunciar como opcional.
  final bool clearable;
  final String first;
  final String last;
  final String? error;
  final String? help;

  Future<void> _pick(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final firstDate = DateTime.parse(first);
    final lastDate = DateTime.parse(last);
    var initial = DateTime.parse(value ?? todayInSaoPaulo());
    if (initial.isBefore(firstDate)) initial = firstDate;
    if (initial.isAfter(lastDate)) initial = lastDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      onChanged(picked.toIso8601String().substring(0, 10));
    }
  }

  @override
  Widget build(BuildContext context) => CfDateField(
    label: optional ? '$label (opcional)' : label,
    value: value == null ? null : formatDate(value),
    onPick: () => _pick(context),
    onClear: clearable ? () => onChanged(null) : null,
    error: error,
    help: help,
  );
}
