import 'package:flutter/material.dart';

import '../components/components.dart';

/// Filtros em folha (RF-M003-11). Devolve o escolhido em "Aplicar" ou
/// [cleared] em "Limpar"; fechar a folha devolve `null` e nada muda.
Future<F?> showFilterSheet<F>(
  BuildContext context, {
  required F current,
  required F cleared,
  required Widget Function(
    BuildContext context,
    F draft,
    ValueChanged<F> update,
  )
  builder,
  String applyLabel = 'Aplicar',
}) {
  var draft = current;
  return showCfSheet<F>(
    context,
    title: 'Filtros',
    builder: (context) => StatefulBuilder(
      builder: (context, setState) =>
          builder(context, draft, (next) => setState(() => draft = next)),
    ),
    footer: Builder(
      builder: (context) => CfFooterActions(
        children: [
          CfButton(
            label: 'Limpar',
            variant: CfButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(cleared),
          ),
          CfButton(
            label: applyLabel,
            onPressed: () => Navigator.of(context).pop(draft),
          ),
        ],
      ),
    ),
  );
}
