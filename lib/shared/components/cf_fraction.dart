import '../../core/decimal.dart';

/// Posição de [value] sobre [total], de 0 a 1, só para desenhar barras e
/// réguas. O valor exibido nunca vem daqui.
double cfFraction(Decimal? value, Decimal? total) {
  if (value == null || total == null) return 0;
  final whole = double.parse(total.value);
  return whole <= 0 ? 0 : (double.parse(value.value) / whole).clamp(0.0, 1.0);
}
