import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../app/theme/app_typography.dart';

/// Conteúdo centralizado, que rola quando a fonte grande não cabe.
class StatusLayout extends StatelessWidget {
  const StatusLayout({
    required this.title,
    this.icon,
    this.busy = false,
    this.lines = const [],
    this.actions = const [],
    super.key,
  });

  final String title;
  final IconData? icon;
  final bool busy;
  final List<String> lines;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.md,
              children: [
                if (icon != null)
                  Icon(icon, size: AppSpacing.xxl, color: c.textSecondary),
                Text(
                  title,
                  style: AppText.title.copyWith(color: c.text),
                  textAlign: TextAlign.center,
                ),
                for (final line in lines)
                  Text(
                    line,
                    style: AppText.body.copyWith(color: c.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                if (busy)
                  const CircularProgressIndicator(
                    semanticsLabel: 'Verificando',
                  ),
                ...actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
