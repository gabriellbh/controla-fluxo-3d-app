import 'package:flutter/material.dart';

import '../../../../shared/components/components.dart';
import '../../domain/material_type.dart';

/// Escolha do tipo, em folha.
Future<MaterialTypeOption?> showTypePickerSheet(
  BuildContext context, {
  required List<MaterialTypeOption> options,
  String? selected,
}) => showCfSheet<MaterialTypeOption>(
  context,
  title: 'Tipo de material',
  builder: (context) => Column(
    children: [
      for (final option in options)
        CfListRow(
          title: option.name,
          status: option.id == selected
              ? const CfStatus(CfStatusKind.ready, label: 'Escolhido')
              : null,
          onTap: () => Navigator.of(context).pop(option),
        ),
    ],
  ),
);
