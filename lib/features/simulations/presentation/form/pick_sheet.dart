import 'package:flutter/material.dart';

import '../../../../shared/components/components.dart';

typedef PickOption = ({String id, String title, String? subtitle});

/// Escolha de um item em folha. Devolve o `id`.
Future<String?> showPickSheet(
  BuildContext context, {
  required String title,
  required List<PickOption> options,
  String? selected,
}) => showCfSheet<String>(
  context,
  title: title,
  builder: (context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final option in options)
        CfListRow(
          title: option.title,
          subtitle: option.subtitle,
          status: option.id == selected
              ? const CfStatus(CfStatusKind.ready, label: 'Escolhido')
              : null,
          onTap: () => Navigator.of(context).pop(option.id),
        ),
    ],
  ),
);
