import 'package:controla_fluxo_3d/features/auth/domain/password_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('RF-M002-01: e-mail obrigatório e válido, sem contar as pontas', () {
    for (final bad in ['', '   ', 'ana', 'ana@', 'ana@x', 'a b@x.com']) {
      expect(emailError(bad), 'Informe um e-mail válido.', reason: bad);
    }
    expect(emailError('  ana@example.test '), isNull);
  });

  test('RF-M002-01: no login, a senha só é obrigatória', () {
    expect(loginPasswordError(''), 'Informe a senha.');
    expect(loginPasswordError(' '), isNull);
  });

  test('RF-M002-06: a senha atual é obrigatória', () {
    expect(currentPasswordError(''), 'A senha atual está incorreta.');
    expect(currentPasswordError('x'), isNull);
  });

  String? next(String value, [String current = 'atual-12345']) =>
      newPasswordError(value, current: current);

  test('RF-M002-06: a nova senha tem 10 caracteres ou mais', () {
    expect(next('12345'), 'Use pelo menos 10 caracteres. Faltam 5.');
    expect(next('123456789'), 'Use pelo menos 10 caracteres. Falta 1.');
    expect(next(''), 'Use pelo menos 10 caracteres. Faltam 10.');
    expect(next('1234567890'), isNull);
  });

  test('RF-M002-06: espaços nas pontas contam', () {
    expect(next('  123456  '), isNull);
  });

  test('RF-M002-06: conta caracteres, e não bytes nem unidades UTF-16', () {
    expect(next('ãéíóúãéíó'), 'Use pelo menos 10 caracteres. Falta 1.');
    expect(next('😀😀😀😀😀'), 'Use pelo menos 10 caracteres. Faltam 5.');
  });

  test('RF-M002-06: até 72 bytes em UTF-8', () {
    expect(next('a' * 72), isNull);
    expect(next('a' * 73), 'A senha é longa demais.');
    expect(next('ã' * 36), isNull);
    expect(next('ã' * 37), 'A senha é longa demais.');
  });

  test('RF-M002-06: a nova é diferente da atual', () {
    expect(
      next('mesma-senha', 'mesma-senha'),
      'A nova senha deve ser diferente da atual.',
    );
  });

  test('RF-M002-06: a repetição é igual à nova', () {
    expect(confirmationError('abc', next: 'abd'), 'As senhas não são iguais.');
    expect(confirmationError('abc', next: 'abc'), isNull);
  });
}
