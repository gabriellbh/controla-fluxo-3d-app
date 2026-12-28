import 'package:bloc_test/bloc_test.dart';
import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/shared/forms/record_form_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Values = ({String name, ParseResult price});

Values _values(String name, String price) =>
    (name: name, price: parseDecimal(price, decimals: 2));

const _target = (id: 'a', version: 3);

void main() {
  final targets = <RecordTarget?>[];
  Object? failure;

  RecordFormCubit<Values> build({
    Map<String, String>? Function(AppErrorCode)? fieldErrors,
  }) {
    targets.clear();
    return RecordFormCubit<Values>(
      initial: _values('PLA', '100'),
      target: _target,
      save: (values, target) async {
        targets.add(target);
        if (failure case final error?) throw error;
        return 'a';
      },
      validate: (v) => v.name.isEmpty ? {'name': 'Preencha.'} : const {},
      reload: () async => (_values('Novo', '5'), (id: 'a', version: 4)),
      fieldErrors: fieldErrors,
    );
  }

  setUp(() => failure = null);

  test('RN-M003-02: 100 e 100,00 são o mesmo valor', () {
    final cubit = build()..change(_values('PLA', '100,00'));
    expect(cubit.state.dirty, isFalse);
    cubit.change(_values('PLA', '1234.5'));
    expect(cubit.state.dirty, isTrue);
  });

  for (final (code, outcome) in [
    (AppErrorCode.unavailable, FormOutcome.failed),
    (AppErrorCode.forbidden, FormOutcome.failed),
    (AppErrorCode.unknownResult, FormOutcome.unknownResult),
    (AppErrorCode.conflict, FormOutcome.conflict),
    (AppErrorCode.notFound, FormOutcome.deleted),
    (AppErrorCode.sessionExpired, FormOutcome.sessionExpired),
  ]) {
    blocTest<RecordFormCubit<Values>, RecordFormState<Values>>(
      'RF-M003-21: ${code.name} vira ${outcome.name}, sem perder o digitado',
      build: build,
      act: (cubit) {
        failure = AppError(code);
        cubit.change(_values('ABS', '1'));
        return cubit.submit();
      },
      verify: (cubit) {
        expect(cubit.state.outcome, outcome);
        expect(cubit.state.values.name, 'ABS');
        expect(cubit.state.dirty, isTrue);
      },
    );
  }

  blocTest<RecordFormCubit<Values>, RecordFormState<Values>>(
    'RN-M003-03: envio duplo grava uma vez',
    build: build,
    act: (cubit) => Future.wait([cubit.submit(), cubit.submit()]),
    verify: (cubit) {
      expect(targets, [_target]);
      expect(cubit.state.outcome, FormOutcome.saved);
      expect(cubit.state.dirty, isFalse);
    },
  );

  blocTest<RecordFormCubit<Values>, RecordFormState<Values>>(
    'RF-M003-22: campo inválido não chega a gravar',
    build: build,
    act: (cubit) async {
      cubit.change(_values('', '1'));
      await cubit.submit();
      expect(cubit.state.errors, {'name': 'Preencha.'});
      cubit.change(_values('x', '1'), field: 'name');
    },
    verify: (cubit) {
      expect(targets, isEmpty);
      expect(cubit.state.attempt, 1);
      expect(cubit.state.errors, isEmpty);
    },
  );

  blocTest<RecordFormCubit<Values>, RecordFormState<Values>>(
    'RF-M003-21: "Continuar vendo" mantém a versão e repete o conflito',
    build: build,
    act: (cubit) async {
      failure = const AppError(AppErrorCode.conflict);
      await cubit.submit();
      cubit.resume();
      await cubit.submit();
    },
    verify: (cubit) {
      expect(targets, [_target, _target]);
      expect(cubit.state.outcome, FormOutcome.conflict);
    },
  );

  blocTest<RecordFormCubit<Values>, RecordFormState<Values>>(
    'RF-M003-21: "Recarregar" traz a versão atual e descarta o digitado',
    build: build,
    act: (cubit) {
      cubit.change(_values('ABS', '1'));
      return cubit.reload();
    },
    verify: (cubit) {
      expect(cubit.state.values, _values('Novo', '5'));
      expect(cubit.state.target, (id: 'a', version: 4));
      expect(cubit.state.dirty, isFalse);
      expect(cubit.state.generation, 1);
    },
  );

  blocTest<RecordFormCubit<Values>, RecordFormState<Values>>(
    'RF-M003-22: nome repetido vai para o campo',
    build: () => build(fieldErrors: (_) => {'name': 'Já existe este nome.'}),
    act: (cubit) {
      failure = const AppError(AppErrorCode.duplicate);
      return cubit.submit();
    },
    verify: (cubit) {
      expect(cubit.state.outcome, FormOutcome.editing);
      expect(cubit.state.errors['name'], 'Já existe este nome.');
    },
  );

  blocTest<RecordFormCubit<Values>, RecordFormState<Values>>(
    'RF-M003-22: sem campo para ligar, o repetido vai para o aviso',
    build: build,
    act: (cubit) {
      failure = const AppError(AppErrorCode.duplicate);
      return cubit.submit();
    },
    verify: (cubit) {
      expect(cubit.state.outcome, FormOutcome.failed);
      expect(cubit.state.failure, AppErrorCode.duplicate);
    },
  );
}
