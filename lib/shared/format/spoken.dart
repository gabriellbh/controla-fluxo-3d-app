/// Texto do leitor de tela onde o visual não basta (RNF-M003-02).
library;

import 'formats.dart';

/// Unidade escrita depois de um número, no singular e no plural.
const _units = {
  'kWh': ('quilowatt-hora', 'quilowatts-hora'),
  'min': ('minuto', 'minutos'),
  'W': ('watt', 'watts'),
  'g': ('grama', 'gramas'),
  'h': ('hora', 'horas'),
};

const _per = {
  'kWh': 'quilowatt-hora',
  'kg': 'quilo',
  'g': 'grama',
  'h': 'hora',
};

final _rate = RegExp(r'/(kWh|kg|g|h)$');
final _quantity = RegExp(r'([\d.,]+)\u00a0(kWh|min|W|g|h)\b');

/// Recebe um texto de `formats.dart` e devolve como ele deve ser lido.
String spokenText(String formatted) {
  if (formatted == notInformed) return 'não informado';
  return formatted
      .replaceFirstMapped(_rate, (m) => ' por ${_per[m[1]]}')
      .replaceAllMapped(_quantity, (m) {
        final (one, many) = _units[m[2]]!;
        return '${m[1]} ${m[1] == '1' ? one : many}';
      });
}
