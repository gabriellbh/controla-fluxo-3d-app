import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimens.dart';
import '../../../app/theme/app_typography.dart';

/// Abertura, até saber se há sessão (RF-M002-03): nem dados, nem login.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.surfaceNav,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.lg,
              children: [
                Text(
                  'Controla Fluxo 3D',
                  style: AppText.headline.copyWith(color: c.text),
                  textAlign: TextAlign.center,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.sm,
                  children: [
                    const SizedBox.square(
                      dimension: AppSizes.iconStatus,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    Flexible(
                      child: Text(
                        'Verificando seu acesso',
                        style: AppText.body.copyWith(color: c.textSecondary),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
