import 'package:flutter/widgets.dart';

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Margem lateral de todas as telas.
  static const screen = EdgeInsets.symmetric(horizontal: lg);
}

abstract final class AppRadius {
  static const small = BorderRadius.all(Radius.circular(6));
  static const medium = BorderRadius.all(Radius.circular(10));
  static const sheet = BorderRadius.vertical(top: Radius.circular(16));
  static const dialog = BorderRadius.all(Radius.circular(16));
}

abstract final class AppSizes {
  /// Miniatura do produto na lista.
  static const double thumbnail = 64;

  /// Foto no alto do detalhe e do cadastro.
  static const double photo = 112;

  /// Colunas da comparação de simulações, sem ampliação de fonte.
  static const double compareLabel = 104;
  static const double compareColumn = 132;

  /// Área de toque mínima (RNF-M003-01).
  static const double touch = 48;
  static const double control = 52;
  static const double header = 56;
  static const double icon = 24;
  static const double iconSmall = 20;
  static const double iconStatus = 16;
}

abstract final class AppMotion {
  static const sheet = Duration(milliseconds: 240);
  static const section = Duration(milliseconds: 180);
  static const curve = Curves.easeOutCubic;

  /// Zera a duração quando o aparelho pede menos movimento (RN-M003-05).
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// A partir desta escala de fonte, colunas viram linhas e botões lado a lado
/// viram um só, com a escolha em folha.
const double kLargeTextScale = 1.4;

bool isLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(16) / 16 > kLargeTextScale;
