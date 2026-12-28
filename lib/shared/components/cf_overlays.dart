import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';
import 'cf_button.dart';

/// Folha inferior com título, fechar e rodapé opcional.
Future<T?> showCfSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  Widget? footer,
  bool enableDrag = true,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  enableDrag: enableDrag,
  sheetAnimationStyle: AnimationStyle(
    duration: AppMotion.of(context, AppMotion.sheet),
  ),
  builder: (context) =>
      _CfSheet(title: title, footer: footer, child: builder(context)),
);

class _CfSheet extends StatelessWidget {
  const _CfSheet({required this.title, required this.child, this.footer});

  final String title;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                4,
                4,
              ),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: AppText.section.copyWith(color: c.text),
                      ),
                    ),
                  ),
                  IconButton(
                    // Respeita o `PopScope` de quem abriu a folha.
                    onPressed: () => Navigator.of(context).maybePop(),
                    tooltip: 'Fechar',
                    icon: const Icon(AppIcons.close),
                    constraints: const BoxConstraints.tightFor(
                      width: AppSizes.touch,
                      height: AppSizes.touch,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: child,
              ),
            ),
            ?footer,
          ],
        ),
      ),
    );
  }
}

/// Confirmação. Os botões ficam empilhados, com o recomendado primeiro.
Future<T?> showCfDialog<T>(
  BuildContext context, {
  required String title,
  required Widget content,
  required List<Widget> Function(BuildContext dialogContext) actions,
}) => showDialog<T>(
  context: context,
  barrierColor: context.colors.scrim,
  builder: (dialogContext) {
    final c = dialogContext.colors;
    return Dialog(
      backgroundColor: c.background,
      elevation: 0,
      insetPadding: const EdgeInsets.all(AppSpacing.xl),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.dialog),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: AppText.title.copyWith(color: c.text)),
            ),
            const SizedBox(height: AppSpacing.md),
            DefaultTextStyle.merge(
              style: AppText.body.copyWith(color: c.textSecondary),
              child: content,
            ),
            const SizedBox(height: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: actions(dialogContext),
            ),
          ],
        ),
      ),
    );
  },
);

@immutable
class CfAction<T> {
  const CfAction({
    required this.value,
    required this.label,
    required this.icon,
    this.danger = false,
  });

  final T value;
  final String label;
  final IconData icon;
  final bool danger;
}

/// Menu de ações de um registro, em folha. Devolve a escolhida.
Future<T?> showCfActionSheet<T>(
  BuildContext context, {
  required String title,
  required List<CfAction<T>> actions,
}) => showCfSheet<T>(
  context,
  title: title,
  builder: (context) {
    final c = context.colors;
    return Column(
      children: [
        for (final action in actions)
          MergeSemantics(
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: () => Navigator.of(context).pop(action.value),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSizes.control,
                  ),
                  child: Row(
                    spacing: AppSpacing.md,
                    children: [
                      Icon(
                        action.icon,
                        size: AppSizes.iconSmall,
                        color: action.danger ? c.loss : c.text,
                      ),
                      Expanded(
                        child: Text(
                          action.label,
                          style: AppText.body.copyWith(
                            color: action.danger ? c.loss : c.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  },
);

/// Como os dois botões se apresentam: o recomendado vem primeiro.
enum CfConfirmKind {
  neutral,

  /// Perder o que foi digitado: continuar é o recomendado.
  discard,

  /// Excluir ou anular: a ação vem primeiro, em vermelho.
  destructive,
}

/// Pergunta com duas saídas. Fechar sem escolher é o mesmo que cancelar.
Future<bool> showCfConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  CfConfirmKind kind = CfConfirmKind.neutral,
}) async {
  final answer = await showCfDialog<bool>(
    context,
    title: title,
    content: Text(message),
    actions: (dialogContext) {
      CfButton button(String label, bool value, CfButtonVariant variant) =>
          CfButton(
            label: label,
            variant: variant,
            onPressed: () => Navigator.of(dialogContext).pop(value),
          );
      return switch (kind) {
        CfConfirmKind.neutral => [
          button(confirmLabel, true, CfButtonVariant.primary),
          button(cancelLabel, false, CfButtonVariant.secondary),
        ],
        CfConfirmKind.discard => [
          button(cancelLabel, false, CfButtonVariant.primary),
          button(confirmLabel, true, CfButtonVariant.danger),
        ],
        CfConfirmKind.destructive => [
          button(confirmLabel, true, CfButtonVariant.dangerSolid),
          button(cancelLabel, false, CfButtonVariant.secondary),
        ],
      };
    },
  );
  return answer ?? false;
}
