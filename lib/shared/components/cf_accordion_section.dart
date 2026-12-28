import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';

/// Seção que abre e fecha em Nova simulação. Fechada, resume o conteúdo e
/// avisa se há erro (RF-M008-01).
class CfAccordionSection extends StatelessWidget {
  const CfAccordionSection({
    required this.title,
    required this.summary,
    required this.open,
    required this.onToggle,
    required this.child,
    this.hasError = false,
    super.key,
  });

  final String title;
  final String summary;
  final bool open;
  final VoidCallback onToggle;
  final Widget child;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 68),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: Row(
                    spacing: AppSpacing.sm,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          spacing: 2,
                          children: [
                            Text(
                              title,
                              style: AppText.bodyStrong.copyWith(color: c.text),
                            ),
                            if (!open)
                              Text(
                                hasError
                                    ? 'Há um campo para corrigir'
                                    : summary,
                                style: AppText.support.copyWith(
                                  color: hasError ? c.loss : c.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (hasError)
                        Icon(
                          AppIcons.error,
                          size: AppSizes.iconSmall,
                          color: c.loss,
                        ),
                      Icon(
                        open ? AppIcons.chevronUp : AppIcons.chevronDown,
                        size: AppSizes.iconSmall,
                        color: c.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: AppMotion.of(context, AppMotion.section),
            curve: AppMotion.curve,
            alignment: Alignment.topCenter,
            child: open
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    child: child,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
