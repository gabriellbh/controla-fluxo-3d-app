import 'package:flutter/material.dart';

import '../components/components.dart';

/// Filtros em folha (RF-M003-11). Devolve o escolhido em "Aplicar" ou
/// [cleared] em "Limpar"; fechar a folha devolve `null` e nada muda. Sem
/// [canApply], aplicar está sempre disponível.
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
  bool Function(F draft)? canApply,
}) {
  final draft = ValueNotifier(current);
  return showCfSheet<F>(
    context,
    title: 'Filtros',
    builder: (context) => ValueListenableBuilder(
      valueListenable: draft,
      builder: (context, value, _) =>
          builder(context, value, (next) => draft.value = next),
    ),
    footer: Builder(
      builder: (context) => CfFooterActions(
        children: [
          CfButton(
            label: 'Limpar',
            variant: CfButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(cleared),
          ),
          ValueListenableBuilder(
            valueListenable: draft,
            builder: (context, value, _) => CfButton(
              label: applyLabel,
              onPressed: canApply?.call(value) ?? true
                  // O valor no toque, não o da última construção.
                  ? () => Navigator.of(context).pop(draft.value)
                  : null,
            ),
          ),
        ],
      ),
    ),
  );
}
