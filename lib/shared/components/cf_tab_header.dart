import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_typography.dart';

/// Título de uma aba, com as ações dela.
class CfTabHeader extends StatelessWidget {
  const CfTabHeader({required this.title, this.actions = const [], super.key});

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => AppMaxTextScale(
    max: AppTextScale.header,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.header),
      child: Padding(
        padding: const EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.xs,
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppText.headline.copyWith(color: context.colors.text),
                ),
              ),
            ),
            ...actions,
          ],
        ),
      ),
    ),
  );
}
