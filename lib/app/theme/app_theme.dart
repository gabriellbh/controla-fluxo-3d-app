import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimens.dart';
import 'app_icons.dart';
import 'app_typography.dart';

/// Tema único do aplicativo, montado só com os tokens do design.
ThemeData buildAppTheme() {
  const c = AppColors.light;

  final scheme = ColorScheme.fromSeed(seedColor: c.highlight).copyWith(
    primary: c.action,
    onPrimary: c.onAction,
    secondary: c.highlight,
    onSecondary: c.onAction,
    secondaryContainer: c.highlightSoft,
    onSecondaryContainer: c.highlight,
    error: c.loss,
    onError: c.background,
    surface: c.background,
    onSurface: c.text,
    onSurfaceVariant: c.textSecondary,
    outline: c.borderField,
    outlineVariant: c.border,
    surfaceTint: Colors.transparent,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.background,
    extensions: const [c],
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (context) => const Icon(AppIcons.back),
      closeButtonIconBuilder: (context) => const Icon(AppIcons.close),
    ),
    textTheme: TextTheme(
      displaySmall: AppText.display,
      headlineSmall: AppText.headline,
      titleLarge: AppText.title,
      titleMedium: AppText.section,
      titleSmall: AppText.bodyStrong,
      bodyLarge: AppText.body,
      bodyMedium: AppText.support,
      labelLarge: AppText.bodyStrong,
      labelMedium: AppText.label,
      labelSmall: AppText.nav,
    ).apply(bodyColor: c.text, displayColor: c.text),
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: c.background,
      foregroundColor: c.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: AppSizes.header,
      titleTextStyle: AppText.section.copyWith(color: c.text),
      shape: Border(bottom: BorderSide(color: c.border)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.background,
      modalBarrierColor: c.scrim,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
      clipBehavior: Clip.antiAlias,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.action,
      contentTextStyle: AppText.label.copyWith(color: c.onAction),
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.medium),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.highlight,
      linearTrackColor: c.border,
    ),
  );
}
