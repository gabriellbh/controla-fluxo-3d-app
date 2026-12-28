/// Peças das telas de acesso.
library;

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/components/components.dart';

/// Campo de senha com "Mostrar" e "Ocultar". O conteúdo nunca é alterado.
class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.label,
    this.autofillHint = AutofillHints.password,
    this.error,
    this.help,
    this.onSubmitted,
    this.enabled = true,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String autofillHint;
  final String? error;
  final String? help;
  final VoidCallback? onSubmitted;
  final bool enabled;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => CfField(
    label: widget.label,
    controller: widget.controller,
    obscure: _hidden,
    autocorrect: false,
    readOnly: !widget.enabled,
    autofillHints: [widget.autofillHint],
    textInputAction: widget.onSubmitted == null
        ? TextInputAction.next
        : TextInputAction.done,
    onSubmitted: widget.onSubmitted,
    error: widget.error,
    help: widget.help,
    trailing: TextButton(
      style: TextButton.styleFrom(
        foregroundColor: context.colors.highlight,
        minimumSize: const Size.square(AppSizes.touch),
        padding: EdgeInsets.zero,
        textStyle: AppText.label.copyWith(fontWeight: FontWeight.w600),
      ),
      onPressed: () => setState(() => _hidden = !_hidden),
      child: Text(_hidden ? 'Mostrar' : 'Ocultar'),
    ),
  );
}
