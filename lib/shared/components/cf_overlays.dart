import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';

/// Folha inferior com título, fechar e rodapé opcional.
Future<T?> showCfSheet<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  Widget? footer,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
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
                    onPressed: () => Navigator.of(context).pop(),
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
