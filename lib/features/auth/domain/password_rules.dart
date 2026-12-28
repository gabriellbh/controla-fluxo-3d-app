/// Validações do login e da troca de senha, iguais às do web. Cada função
/// devolve a mensagem, ou nulo se o valor serve. A senha nunca é alterada:
/// espaços nas pontas contam.
library;

const passwordMinLength = 10;
const passwordMaxBytes = 72;

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

String? emailError(String value) =>
    _email.hasMatch(value.trim()) ? null : 'Informe um e-mail válido.';

String? loginPasswordError(String value) =>
    value.isEmpty ? 'Informe a senha.' : null;

String? currentPasswordError(String value) =>
    value.isEmpty ? 'A senha atual está incorreta.' : null;

String? newPasswordError(String value, {required String current}) {
  final missing = passwordMinLength - value.runes.length;
  if (missing > 0) {
    return 'Use pelo menos $passwordMinLength caracteres. '
        '${missing == 1 ? 'Falta' : 'Faltam'} $missing.';
  }
  if (_utf8Length(value) > passwordMaxBytes) return 'A senha é longa demais.';
  if (value == current) return 'A nova senha deve ser diferente da atual.';
  return null;
}

String? confirmationError(String value, {required String next}) =>
    value == next ? null : 'As senhas não são iguais.';

/// `domain/` não importa `dart:convert`.
int _utf8Length(String value) => value.runes.fold(
  0,
  (sum, rune) =>
      sum +
      (rune < 0x80
          ? 1
          : rune < 0x800
          ? 2
          : rune < 0x10000
          ? 3
          : 4),
);
