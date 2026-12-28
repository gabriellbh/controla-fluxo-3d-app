import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';

/// Divisões do motor com 40 casas.
Decimal divide(Decimal a, Decimal b) => divideDecimals(a, b, scale: 40);

/// Elimina o resíduo das dízimas antes de arredondar, comparar ou devolver.
Decimal clean(Decimal value) => roundDecimal(value, 20);

/// Limpeza do preço antes de ir a centavos. O custo unitário chega já limpo em
/// 20 casas, e a divisão por `1 − taxas` amplia o que sobrou dele.
Decimal cleanPrice(Decimal value) => roundDecimal(value, 12);
