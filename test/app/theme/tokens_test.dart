import 'dart:convert';
import 'dart:io';

import 'package:controla_fluxo_3d/app/theme/app_colors.dart';
import 'package:controla_fluxo_3d/app/theme/app_dimens.dart';
import 'package:controla_fluxo_3d/app/theme/app_theme.dart';
import 'package:controla_fluxo_3d/app/theme/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _tokens = jsonDecode(
  File('docs/design-controla-fluxo-3d/tokens.json').readAsStringSync(),
) as Map<String, Object?>;

Map<String, Object?> _group(String name) =>
    _tokens[name]! as Map<String, Object?>;

String _hex(Color color) =>
    '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

void main() {
  test('RF-M003-07: as cores são as do tokens.json', () {
    const c = AppColors.light;
    final colors = {
      'background': c.background,
      'surface': c.surface,
      'surfaceNav': c.surfaceNav,
      'text': c.text,
      'textSecondary': c.textSecondary,
      'border': c.border,
      'borderField': c.borderField,
      'action': c.action,
      'onAction': c.onAction,
      'highlight': c.highlight,
      'highlightSoft': c.highlightSoft,
      'profit': c.profit,
      'profitSoft': c.profitSoft,
      'loss': c.loss,
      'lossSoft': c.lossSoft,
      'warning': c.warning,
      'warningSoft': c.warningSoft,
      'chart1': c.chart1,
      'chart2': c.chart2,
      'chart3': c.chart3,
    };

    expect(
      {for (final MapEntry(:key, :value) in colors.entries) key: _hex(value)},
      {
        for (final MapEntry(:key, :value) in _group('color').entries)
          key: (value! as Map<String, Object?>)['value'],
      },
    );
  });

  test('RF-M003-07: os estilos de texto são os do tokens.json', () {
    final styles = {
      'display': AppText.display,
      'headline': AppText.headline,
      'title': AppText.title,
      'section': AppText.section,
      'bodyStrong': AppText.bodyStrong,
      'body': AppText.body,
      'label': AppText.label,
      'support': AppText.support,
      'nav': AppText.nav,
    };

    for (final MapEntry(key: name, value: style) in styles.entries) {
      final token = _group('typography')[name]! as Map<String, Object?>;
      // Botão e cabeçalho usam o estilo sem herdar do tema.
      expect(style.fontFamily, 'Roboto', reason: name);
      expect(style.fontSize, token['fontSize'], reason: name);
      expect(
        style.height! * style.fontSize!,
        closeTo(token['lineHeight']! as num, 0.001),
        reason: name,
      );
      expect(style.fontWeight!.value, token['fontWeight'], reason: name);
      expect(style.letterSpacing, token['letterSpacing'], reason: name);
      expect(style.fontFeatures, const [
        FontFeature.tabularFigures(),
      ], reason: name);
    }
  });

  test('RF-M003-08: os limites de ampliação são os do tokens.json', () {
    num max(String name) =>
        (_group('typography')[name]! as Map<String, Object?>)['maxTextScale']!
            as num;

    expect(AppTextScale.display, max('display'));
    expect(AppTextScale.nav, max('nav'));
    expect(AppTextScale.header, 1.4);
  });

  test('RF-M003-07: espaços, raios, tamanhos e movimento', () {
    expect({
      'xs': AppSpacing.xs,
      'sm': AppSpacing.sm,
      'md': AppSpacing.md,
      'lg': AppSpacing.lg,
      'xl': AppSpacing.xl,
      'xxl': AppSpacing.xxl,
      'screenMargin': AppSpacing.screen.left,
    }, _group('spacing'));
    expect({
      'small': AppRadius.small.topLeft.x,
      'medium': AppRadius.medium.topLeft.x,
      'sheet': AppRadius.sheet.topLeft.x,
      'dialog': AppRadius.dialog.topLeft.x,
    }, _group('radius'));
    expect({
      'touch': AppSizes.touch,
      'control': AppSizes.control,
      'header': AppSizes.header,
      'icon': AppSizes.icon,
      'iconSmall': AppSizes.iconSmall,
      'iconStatus': AppSizes.iconStatus,
    }, _group('size'));
    expect(AppMotion.sheet.inMilliseconds, 240);
    expect(AppMotion.section.inMilliseconds, 180);
  });

  test('RF-M003-07: o tema usa os tokens', () {
    final theme = buildAppTheme();
    const c = AppColors.light;

    expect(theme.extension<AppColors>(), c);
    expect(theme.dividerTheme.color, c.border);
    expect(theme.bottomSheetTheme.backgroundColor, c.background);
    expect(theme.bottomSheetTheme.modalBarrierColor, c.scrim);
    expect(theme.scaffoldBackgroundColor, c.background);
  });
}
