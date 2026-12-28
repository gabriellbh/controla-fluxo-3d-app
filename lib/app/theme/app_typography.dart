import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Oito estilos, com a fonte do sistema: SF Pro no iOS e Roboto no Android.
/// Todos usam algarismos tabulares, para os valores alinharem em coluna.
abstract final class AppText {
  static const _tabular = [FontFeature.tabularFigures()];

  /// Botão, cabeçalho e aviso breve usam o estilo sem herdar do tema: sem a
  /// família aqui, o iOS não usaria a SF.
  static String _family(double size) => switch (defaultTargetPlatform) {
    TargetPlatform.iOS || TargetPlatform.macOS =>
      size < 20 ? 'CupertinoSystemText' : 'CupertinoSystemDisplay',
    _ => 'Roboto',
  };

  static TextStyle _style(
    double size,
    double line,
    FontWeight weight, [
    double spacing = 0,
  ]) => TextStyle(
    fontFamily: _family(size),
    fontSize: size,
    height: line / size,
    fontWeight: weight,
    letterSpacing: spacing,
    fontFeatures: _tabular,
    leadingDistribution: TextLeadingDistribution.even,
  );

  /// O valor principal da tela. Usar com [AppTextScale.display].
  static final display = _style(36, 42, FontWeight.w600, -0.72);

  /// Valor de apoio e título de aba.
  static final headline = _style(24, 30, FontWeight.w600, -0.24);

  /// Diálogos e valores médios.
  static final title = _style(20, 26, FontWeight.w600);

  /// Título de seção, de folha e de tela interna.
  static final section = _style(18, 24, FontWeight.w600);

  static final bodyStrong = _style(16, 22, FontWeight.w600);
  static final body = _style(16, 22, FontWeight.w400);

  /// Rótulo de campo e situação.
  static final label = _style(14, 20, FontWeight.w500);

  /// Origem, ajuda e apoio.
  static final support = _style(14, 20, FontWeight.w400);

  /// Só na barra inferior. Usar com [AppTextScale.nav].
  static final nav = _style(12, 16, FontWeight.w500);
}

/// Limites de ampliação. O resto do texto cresce até 200%.
abstract final class AppTextScale {
  /// `R$ 4.812,60` precisa caber em 360 px sem quebrar.
  static const double display = 1.5;

  /// Cinco itens dividem 360 px.
  static const double nav = 1.15;

  static const double header = 1.4;
}

class AppMaxTextScale extends StatelessWidget {
  const AppMaxTextScale({required this.max, required this.child, super.key});

  final double max;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      MediaQuery.withClampedTextScaling(maxScaleFactor: max, child: child);
}
