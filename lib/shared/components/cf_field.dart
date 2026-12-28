import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';
import 'cf_status.dart';

/// Campo de texto e de valor. A conversão e a validação ficam em
/// `core/decimal_math.dart`; aqui só entra texto.
class CfField extends StatefulWidget {
  const CfField({
    required this.label,
    required this.controller,
    this.onChanged,
    this.prefix,
    this.unit,
    this.origin,
    this.suggested,
    this.onReset,
    this.help,
    this.error,
    this.placeholder,
    this.decimal = false,
    this.enabled = true,
    this.obscure = false,
    this.maxLines = 1,
    this.textInputAction = TextInputAction.next,
    this.focusNode,
    this.trailing,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  /// `R$`, antes do valor.
  final String? prefix;

  /// `g`, `%`, `/kWh`, depois do valor.
  final String? unit;

  /// De onde veio o valor sugerido, como "De Configurações".
  final String? origin;

  /// Valor sugerido já formatado. Com [onReset], o campo está ajustado.
  final String? suggested;
  final VoidCallback? onReset;

  final String? help;
  final String? error;
  final String? placeholder;
  final bool decimal;
  final bool enabled;
  final bool obscure;
  final int maxLines;
  final TextInputAction textInputAction;
  final FocusNode? focusNode;
  final Widget? trailing;

  @override
  State<CfField> createState() => _CfFieldState();
}

class _CfFieldState extends State<CfField> {
  FocusNode? _ownNode;

  FocusNode get _node => widget.focusNode ?? (_ownNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(CfField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownNode)?.removeListener(_onFocus);
      _node.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    _node.removeListener(_onFocus);
    _ownNode?.dispose();
    super.dispose();
  }

  // Tocar em um decimal preenchido seleciona tudo, para digitar por cima (RF-M003-18).
  void _onFocus() {
    if (!mounted) return;
    if (_node.hasFocus && widget.decimal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_node.hasFocus) return;
        widget.controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: widget.controller.text.length,
        );
      });
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final focused = _node.hasFocus;
    final hasError = widget.error != null;
    final adjusted = widget.onReset != null;
    final secondary = AppText.body.copyWith(color: c.textSecondary);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: Text(
            widget.label,
            style: AppText.label.copyWith(color: c.text),
          ),
        ),
        Container(
          constraints: const BoxConstraints(minHeight: AppSizes.control),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: widget.enabled ? c.background : c.surface,
            borderRadius: AppRadius.medium,
            border: Border.all(
              color: hasError
                  ? c.loss
                  : (focused ? c.highlight : c.borderField),
              width: hasError || focused ? 2 : 1,
            ),
          ),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              if (widget.prefix != null) Text(widget.prefix!, style: secondary),
              Expanded(
                child: Semantics(
                  label: widget.label,
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _node,
                    enabled: widget.enabled,
                    obscureText: widget.obscure,
                    maxLines: widget.obscure ? 1 : widget.maxLines,
                    onChanged: widget.onChanged,
                    textInputAction: widget.maxLines > 1
                        ? TextInputAction.newline
                        : widget.textInputAction,
                    keyboardType: widget.decimal
                        ? const TextInputType.numberWithOptions(decimal: true)
                        : (widget.maxLines > 1
                              ? TextInputType.multiline
                              : null),
                    inputFormatters: widget.decimal
                        ? [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))]
                        : null,
                    cursorColor: c.highlight,
                    style: (widget.decimal ? AppText.bodyStrong : AppText.body)
                        .copyWith(color: c.text),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: widget.placeholder,
                      hintStyle: secondary,
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
              ),
              if (widget.unit != null) Text(widget.unit!, style: secondary),
              if (widget.trailing != null) widget.trailing!,
            ],
          ),
        ),
        if (adjusted)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            children: [
              const CfStatus(CfStatusKind.adjusted),
              TextButton(
                onPressed: widget.onReset,
                style: TextButton.styleFrom(
                  foregroundColor: c.highlight,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(AppSizes.touch, AppSizes.touch),
                  textStyle: AppText.label.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(
                  widget.suggested == null
                      ? 'Voltar ao sugerido'
                      : 'Voltar ao sugerido (${widget.suggested})',
                ),
              ),
            ],
          )
        else if (widget.origin != null)
          Text(
            widget.origin!,
            style: AppText.support.copyWith(color: c.textSecondary),
          ),
        if (hasError)
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Icon(AppIcons.error, size: 18, color: c.loss),
                Expanded(
                  child: Text(
                    widget.error!,
                    style: AppText.support.copyWith(color: c.loss),
                  ),
                ),
              ],
            ),
          ),
        if (widget.help != null)
          Text(
            widget.help!,
            style: AppText.support.copyWith(color: c.textSecondary),
          ),
      ],
    );
  }
}

/// Campo que abre uma escolha: folha, seletor de data ou outra tela.
class CfSelectField extends StatelessWidget {
  const CfSelectField({
    required this.label,
    required this.onTap,
    this.value,
    this.placeholder = 'Escolher',
    this.icon,
    this.trailingIcon = AppIcons.chevronDown,
    this.help,
    super.key,
  });

  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback? onTap;
  final IconData? icon;
  final IconData trailingIcon;
  final String? help;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: Text(label, style: AppText.label.copyWith(color: c.text)),
        ),
        Semantics(
          button: true,
          label: label,
          value: value ?? placeholder,
          excludeSemantics: true,
          onTap: onTap,
          child: Material(
            color: c.background,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.medium,
              side: BorderSide(color: c.borderField),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSizes.control),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
                  child: Row(
                    spacing: AppSpacing.sm,
                    children: [
                      if (icon != null)
                        Icon(
                          icon,
                          size: AppSizes.iconSmall,
                          color: c.textSecondary,
                        ),
                      Expanded(
                        child: Text(
                          value ?? placeholder,
                          style: AppText.body.copyWith(
                            color: value == null ? c.textSecondary : c.text,
                          ),
                        ),
                      ),
                      Icon(
                        trailingIcon,
                        size: AppSizes.iconSmall,
                        color: c.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (help != null)
          Text(help!, style: AppText.support.copyWith(color: c.textSecondary)),
      ],
    );
  }
}

class CfSearchField extends StatelessWidget {
  const CfSearchField({
    required this.hint,
    required this.controller,
    required this.onChanged,
    super.key,
  });

  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: AppRadius.medium,
      borderSide: BorderSide(color: color, width: width),
    );
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: AppText.body.copyWith(color: c.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppText.body.copyWith(color: c.textSecondary),
        prefixIcon: Icon(
          AppIcons.search,
          size: AppSizes.iconSmall,
          color: c.textSecondary,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        enabledBorder: border(c.borderField, 1),
        focusedBorder: border(c.highlight, 2),
      ),
    );
  }
}

/// Quantidade com menos e mais, também digitável.
class CfStepper extends StatelessWidget {
  const CfStepper({
    required this.semanticLabel,
    required this.controller,
    required this.onChanged,
    required this.onDecrement,
    required this.onIncrement,
    super.key,
  });

  final String semanticLabel;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget button(IconData icon, String label, VoidCallback? onPressed) =>
        IconButton(
          onPressed: onPressed,
          tooltip: label,
          icon: Icon(icon, size: AppSizes.iconSmall),
          color: c.text,
          constraints: const BoxConstraints.tightFor(width: 50, height: 50),
        );
    return Container(
      width: isLargeText(context) ? 200 : 156,
      decoration: BoxDecoration(
        borderRadius: AppRadius.medium,
        border: Border.all(color: c.borderField),
      ),
      child: Row(
        children: [
          button(AppIcons.remove, 'Diminuir $semanticLabel', onDecrement),
          Expanded(
            child: Semantics(
              label: semanticLabel,
              child: TextField(
                controller: controller,
                onChanged: onChanged,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: AppText.bodyStrong.copyWith(color: c.text),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
          ),
          button(AppIcons.add, 'Aumentar $semanticLabel', onIncrement),
        ],
      ),
    );
  }
}
