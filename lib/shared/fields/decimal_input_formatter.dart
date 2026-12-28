import 'package:flutter/services.dart';

final _currency = RegExp(r'R\$|\s');

/// Ponto digitado vira vírgula, e some em campo inteiro. No texto colado, só
/// saem `R$` e espaços: quem decide se ele vale é o `parseDecimal`
/// (RF-M003-15).
class DecimalInputFormatter extends TextInputFormatter {
  const DecimalInputFormatter({this.integer = false});

  final bool integer;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final before = oldValue.text;
    final after = newValue.text;
    final (start, end) = _insertedRange(oldValue, newValue);
    final inserted = end - start;

    if (inserted == 1 && after[start] == '.') {
      if (integer) return oldValue;
      return newValue.copyWith(text: after.replaceRange(start, end, ','));
    }
    if (inserted > 1 && after != before) {
      final clean = after.replaceAll(_currency, '');
      if (clean != after) {
        return TextEditingValue(
          text: clean,
          selection: TextSelection.collapsed(offset: clean.length),
        );
      }
    }
    return newValue;
  }

  /// Trecho de [newValue] que entrou no lugar da seleção anterior.
  (int, int) _insertedRange(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final before = oldValue.text;
    final after = newValue.text;
    final selection = oldValue.selection;
    if (selection.isValid) {
      final head = before.substring(0, selection.start);
      final tail = before.substring(selection.end);
      if (after.length >= head.length + tail.length &&
          after.startsWith(head) &&
          after.endsWith(tail)) {
        return (head.length, after.length - tail.length);
      }
    }
    // Apagar, ou teclado sem seleção informada: compara as pontas.
    var start = 0;
    while (start < before.length &&
        start < after.length &&
        before[start] == after[start]) {
      start++;
    }
    var end = after.length;
    var oldEnd = before.length;
    while (end > start &&
        oldEnd > start &&
        before[oldEnd - 1] == after[end - 1]) {
      end--;
      oldEnd--;
    }
    return (start, end);
  }
}
