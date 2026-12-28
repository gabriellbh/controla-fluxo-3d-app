import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_typography.dart';
import 'cf_field.dart';

/// Duração em horas e minutos (RF-M003-16). Com a fonte ampliada, um campo fica
/// sobre o outro.
class CfDurationField extends StatelessWidget {
  const CfDurationField({
    required this.label,
    required this.hours,
    required this.minutes,
    this.onChanged,
    this.hoursFocus,
    this.minutesFocus,
    this.error,
    super.key,
  });

  final String label;
  final TextEditingController hours;
  final TextEditingController minutes;
  final VoidCallback? onChanged;
  final FocusNode? hoursFocus;
  final FocusNode? minutesFocus;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget part(
      String name,
      String unit,
      TextEditingController controller,
      FocusNode? focus,
    ) => CfField(
      label: name,
      semanticLabel: '$label, ${name.toLowerCase()}',
      unit: unit,
      controller: controller,
      focusNode: focus,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      onChanged: (_) => onChanged?.call(),
    );
    final parts = [
      part('Horas', 'h', hours, hoursFocus),
      part('Minutos', 'min', minutes, minutesFocus),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(label, style: AppText.label.copyWith(color: c.text)),
        if (isLargeText(context))
          ...parts
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [for (final field in parts) Expanded(child: field)],
          ),
        if (error != null) CfFieldError(error!),
      ],
    );
  }
}
