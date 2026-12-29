const _suffix = ' (cópia)';

/// O limite do nome, contado como no formulário.
const _max = 150;

/// RN-009-28: corta o original para caber o sufixo, sem partir um caractere.
String copyName(String name) {
  const room = _max - _suffix.length;
  if (name.length <= room) return '$name$_suffix';
  final kept = StringBuffer();
  for (final rune in name.runes) {
    final character = String.fromCharCode(rune);
    if (kept.length + character.length > room) break;
    kept.write(character);
  }
  return '${kept.toString().trimRight()}$_suffix';
}
