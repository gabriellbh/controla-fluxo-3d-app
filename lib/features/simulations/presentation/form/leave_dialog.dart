import 'package:flutter/material.dart';

import '../../../../shared/components/components.dart';

enum LeaveChoice { keep, discard }

/// `null` continua editando.
Future<LeaveChoice?> showLeaveDialog(BuildContext context, {String? name}) =>
    showCfDialog<LeaveChoice>(
      context,
      title: 'Guardar como rascunho?',
      content: Text(
        'O rascunho ${name == null ? 'desta simulação' : 'de $name'} fica '
        'neste aparelho até você salvar ou descartar.',
      ),
      actions: (dialogContext) => [
        CfButton(
          label: 'Guardar rascunho',
          onPressed: () => Navigator.of(dialogContext).pop(LeaveChoice.keep),
        ),
        CfButton(
          label: 'Descartar',
          variant: CfButtonVariant.danger,
          onPressed: () => Navigator.of(dialogContext).pop(LeaveChoice.discard),
        ),
        CfButton(
          label: 'Continuar editando',
          variant: CfButtonVariant.text,
          onPressed: () => Navigator.of(dialogContext).pop(),
        ),
      ],
    );
