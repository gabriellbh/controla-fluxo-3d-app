import 'package:flutter/material.dart';

/// Cores semânticas do design. Nenhuma tela usa [Color] direto (RF-M003-07).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceNav,
    required this.text,
    required this.textSecondary,
    required this.border,
    required this.borderField,
    required this.action,
    required this.onAction,
    required this.highlight,
    required this.highlightSoft,
    required this.profit,
    required this.profitSoft,
    required this.loss,
    required this.lossSoft,
    required this.warning,
    required this.warningSoft,
    required this.chart1,
    required this.chart2,
    required this.chart3,
    required this.scrim,
  });

  static const light = AppColors(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF5F5F5),
    surfaceNav: Color(0xFFF5F7F9),
    text: Color(0xFF0A0A0A),
    textSecondary: Color(0xFF636363),
    border: Color(0xFFE5E5E5),
    borderField: Color(0xFF868686),
    action: Color(0xFF171717),
    onAction: Color(0xFFFAFAFA),
    highlight: Color(0xFF1554B8),
    highlightSoft: Color(0xFFDCE9FD),
    profit: Color(0xFF197037),
    profitSoft: Color(0xFFE8F3EB),
    loss: Color(0xFFC9000C),
    lossSoft: Color(0xFFFDECEC),
    warning: Color(0xFF8A4B00),
    warningSoft: Color(0xFFFFF4E5),
    chart1: Color(0xFF1554B8),
    chart2: Color(0xFF33854A),
    chart3: Color(0xFFBB6802),
    scrim: Color(0x800A0A0A),
  );

  final Color background;
  final Color surface;
  final Color surfaceNav;
  final Color text;
  final Color textSecondary;
  final Color border;
  final Color borderField;
  final Color action;
  final Color onAction;
  final Color highlight;
  final Color highlightSoft;
  final Color profit;
  final Color profitSoft;
  final Color loss;
  final Color lossSoft;
  final Color warning;
  final Color warningSoft;
  final Color chart1;
  final Color chart2;
  final Color chart3;
  final Color scrim;

  // Só há tema claro na primeira versão (DM12), então não há o que variar.
  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) => this;
}

extension AppColorsContext on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
