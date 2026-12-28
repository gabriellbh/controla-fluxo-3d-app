import 'package:flutter/material.dart';

import '../components/components.dart';

/// Exclusão recusada por o registro estar em uso. Com [archiveLabel], oferece
/// arquivar e devolve `true` se escolhido.
Future<bool> showInUseDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? archiveLabel,
}) async {
  final archive = await showCfDialog<bool>(
    context,
    title: title,
    content: Text(message),
    actions: (dialog) => [
      if (archiveLabel != null)
        CfButton(
          label: archiveLabel,
          onPressed: () => Navigator.pop(dialog, true),
        ),
      CfButton(
        label: 'Voltar',
        variant: CfButtonVariant.secondary,
        onPressed: () => Navigator.pop(dialog, false),
      ),
    ],
  );
  return archive ?? false;
}
