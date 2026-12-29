/// O que se pergunta antes de gravar (RF-M008-12).
library;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../domain/simulation.dart';

/// Com a fonte ampliada, um botão só abre a escolha.
Future<SimulationStatus?> showStatusSheet(BuildContext context) =>
    showCfSheet<SimulationStatus>(
      context,
      title: 'Salvar simulação',
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          CfButton(
            label: 'Salvar aprovada',
            onPressed: () =>
                Navigator.of(context).pop(SimulationStatus.approved),
          ),
          CfButton(
            label: 'Salvar em análise',
            variant: CfButtonVariant.secondary,
            onPressed: () =>
                Navigator.of(context).pop(SimulationStatus.underReview),
          ),
        ],
      ),
    );

/// O nome, ou `null` se a pessoa desistiu.
Future<String?> askName(BuildContext context) =>
    showDialog<String>(context: context, builder: (_) => const _NameDialog());

class _NameDialog extends StatefulWidget {
  const _NameDialog();

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _name = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _confirm() {
    final name = _name.text.trim();
    final error = textError(name, required: true, maxLength: 150);
    if (error != null) return setState(() => _error = error);
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Dê um nome para salvar'),
    scrollable: true,
    content: CfField(
      label: 'Nome da peça',
      controller: _name,
      error: _error,
      maxLength: 150,
      textInputAction: TextInputAction.done,
      onSubmitted: _confirm,
    ),
    actionsOverflowButtonSpacing: AppSpacing.sm,
    actions: [
      CfButton(
        label: 'Cancelar',
        variant: CfButtonVariant.text,
        onPressed: () => Navigator.of(context).pop(),
      ),
      CfButton(label: 'Salvar', onPressed: _confirm),
    ],
  );
}
