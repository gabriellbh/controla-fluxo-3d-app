import 'package:flutter/material.dart';

import '../components/cf_field.dart';
import 'decimal_field_controller.dart';
import 'decimal_input_formatter.dart';

/// Campo numérico pronto. A tela escolhe o tipo, e não a configuração.
class DecimalField extends StatefulWidget {
  const DecimalField({
    required this.label,
    required this.controller,
    this.prefix,
    this.unit,
    this.optional = false,
    this.error,
    this.help,
    this.origin,
    this.suggested,
    this.onReset,
    this.onChanged,
    this.focusNode,
    this.textInputAction = TextInputAction.next,
    this.enabled = true,
    super.key,
  });

  /// Dinheiro. O controller tem 2 casas, ou as que a regra pedir.
  const DecimalField.money({
    required this.label,
    required this.controller,
    this.unit,
    this.optional = false,
    this.error,
    this.help,
    this.origin,
    this.suggested,
    this.onReset,
    this.onChanged,
    this.focusNode,
    this.textInputAction = TextInputAction.next,
    this.enabled = true,
    super.key,
  }) : prefix = r'R$';

  const DecimalField.percent({
    required this.label,
    required this.controller,
    this.optional = false,
    this.error,
    this.help,
    this.origin,
    this.suggested,
    this.onReset,
    this.onChanged,
    this.focusNode,
    this.textInputAction = TextInputAction.next,
    this.enabled = true,
    super.key,
  }) : prefix = null,
       unit = '%';

  const DecimalField.weight({
    required this.label,
    required this.controller,
    this.optional = false,
    this.error,
    this.help,
    this.origin,
    this.suggested,
    this.onReset,
    this.onChanged,
    this.focusNode,
    this.textInputAction = TextInputAction.next,
    this.enabled = true,
    super.key,
  }) : prefix = null,
       unit = 'g';

  const DecimalField.power({
    required this.label,
    required this.controller,
    this.optional = false,
    this.error,
    this.help,
    this.origin,
    this.suggested,
    this.onReset,
    this.onChanged,
    this.focusNode,
    this.textInputAction = TextInputAction.next,
    this.enabled = true,
    super.key,
  }) : prefix = null,
       unit = 'W';

  final String label;
  final DecimalFieldController controller;
  final String? prefix;
  final String? unit;
  final bool optional;
  final String? error;
  final String? help;
  final String? origin;
  final String? suggested;
  final VoidCallback? onReset;

  /// Só o que a pessoa digita; a reformatação ao sair não avisa.
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  final TextInputAction textInputAction;
  final bool enabled;

  @override
  State<DecimalField> createState() => _DecimalFieldState();
}

class _DecimalFieldState extends State<DecimalField> {
  FocusNode? _ownNode;
  late FocusNode _node;

  void _onFocus() => widget.controller.focusChanged(focused: _node.hasFocus);

  void _attach() {
    _node = widget.focusNode ?? (_ownNode ??= FocusNode());
    _node.addListener(_onFocus);
  }

  @override
  void initState() {
    super.initState();
    _attach();
  }

  @override
  void didUpdateWidget(DecimalField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      _node.removeListener(_onFocus);
      _attach();
    }
  }

  @override
  void dispose() {
    _node.removeListener(_onFocus);
    _ownNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final integer = widget.controller.decimals == 0;
    return CfField(
      label: widget.optional ? '${widget.label} (opcional)' : widget.label,
      controller: widget.controller,
      focusNode: _node,
      prefix: widget.prefix,
      unit: widget.unit,
      error: widget.error,
      help: widget.help,
      origin: widget.origin,
      suggested: widget.suggested,
      onReset: widget.onReset,
      onChanged: widget.onChanged,
      textInputAction: widget.textInputAction,
      enabled: widget.enabled,
      decimal: true,
      keyboardType: integer ? TextInputType.number : null,
      inputFormatters: [DecimalInputFormatter(integer: integer)],
    );
  }
}
