import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/app_error.dart';
import '../../core/records.dart';

export '../../core/records.dart' show RecordTarget;

enum FormOutcome {
  editing,
  saving,
  saved,
  failed,
  unknownResult,
  conflict,
  deleted,
  sessionExpired,
}

final class RecordFormState<V> {
  const RecordFormState({
    required this.initial,
    required this.values,
    this.target,
    this.errors = const {},
    this.outcome = FormOutcome.editing,
    this.savedId,
    this.failure,
    this.attempt = 0,
    this.generation = 0,
  });

  final V initial;
  final V values;

  /// Ausente na criação.
  final RecordTarget? target;

  /// Por campo, na ordem da tela.
  final Map<String, String> errors;
  final FormOutcome outcome;
  final String? savedId;
  final AppErrorCode? failure;

  /// Envios recusados nos campos: cada um leva o foco ao primeiro.
  final int attempt;

  /// Recargas: a tela preenche os campos de novo.
  final int generation;

  bool get dirty => values != initial;

  RecordFormState<V> copyWith({
    V? initial,
    V? values,
    RecordTarget? target,
    Map<String, String>? errors,
    FormOutcome? outcome,
    String? savedId,
    AppErrorCode? failure,
    int? attempt,
    int? generation,
  }) => RecordFormState(
    initial: initial ?? this.initial,
    values: values ?? this.values,
    target: target ?? this.target,
    errors: errors ?? this.errors,
    outcome: outcome ?? this.outcome,
    savedId: savedId ?? this.savedId,
    failure: failure ?? this.failure,
    attempt: attempt ?? this.attempt,
    generation: generation ?? this.generation,
  );
}

/// Envio de um cadastro. [V] são os valores **lidos** dos campos, com igualdade
/// por conteúdo, como um record: `100` e `100,00` são iguais. Para um campo
/// numérico, guardar o `ParseResult`, para o texto inválido contar como
/// alteração.
class RecordFormCubit<V> extends Cubit<RecordFormState<V>> {
  RecordFormCubit({
    required V initial,
    required this._save,
    RecordTarget? target,
    this._validate,
    this._reload,
    this._fieldErrors,
  }) : super(
         RecordFormState(initial: initial, values: initial, target: target),
       );

  final Future<String> Function(V values, RecordTarget? target) _save;
  final Map<String, String> Function(V values)? _validate;
  final Future<(V, RecordTarget)> Function()? _reload;

  /// Liga `duplicate` e `missingReference` a um campo; `null` deixa o aviso no
  /// topo.
  final Map<String, String>? Function(AppErrorCode code)? _fieldErrors;

  void change(V values, {String? field}) => emit(
    state.copyWith(
      values: values,
      errors: field == null ? null : ({...state.errors}..remove(field)),
    ),
  );

  /// Regra que cruza campos: atualiza o erro de um quando outro muda.
  void setError(String field, String? message) {
    final errors = {...state.errors}..remove(field);
    if (message != null) errors[field] = message;
    emit(state.copyWith(errors: errors));
  }

  Future<void> submit() async {
    // Envio duplo não acontece (RN-M003-03).
    if (state.outcome == FormOutcome.saving ||
        state.outcome == FormOutcome.saved) {
      return;
    }
    final errors = _validate?.call(state.values) ?? const {};
    if (errors.isNotEmpty) return _refuse(errors);

    emit(state.copyWith(errors: const {}, outcome: FormOutcome.saving));
    try {
      final id = await _save(state.values, state.target);
      if (isClosed) return;
      emit(
        state.copyWith(
          initial: state.values,
          savedId: id,
          outcome: FormOutcome.saved,
        ),
      );
    } on Object catch (cause) {
      if (isClosed) return;
      _fail(cause);
    }
  }

  /// Traz a versão atual e descarta o digitado (RF-M003-21).
  Future<void> reload() async {
    final reload = _reload;
    if (reload == null) return;
    emit(state.copyWith(outcome: FormOutcome.saving));
    try {
      final (values, target) = await reload();
      if (isClosed) return;
      emit(
        state.copyWith(
          initial: values,
          values: values,
          target: target,
          errors: const {},
          outcome: FormOutcome.editing,
          generation: state.generation + 1,
        ),
      );
    } on Object catch (cause) {
      if (isClosed) return;
      _fail(cause);
    }
  }

  /// Fecha o aviso sem trocar a versão: salvar de novo repete o conflito.
  void resume() => emit(state.copyWith(outcome: FormOutcome.editing));

  void _refuse(Map<String, String> errors) => emit(
    state.copyWith(
      errors: errors,
      outcome: FormOutcome.editing,
      attempt: state.attempt + 1,
    ),
  );

  void _fail(Object cause) {
    final code = cause is AppError ? cause.code : AppErrorCode.unknown;
    if (code == AppErrorCode.duplicate ||
        code == AppErrorCode.missingReference) {
      final errors = _fieldErrors?.call(code);
      if (errors != null) return _refuse(errors);
    }
    emit(
      state.copyWith(
        failure: code,
        outcome: switch (code) {
          AppErrorCode.conflict => FormOutcome.conflict,
          AppErrorCode.notFound => FormOutcome.deleted,
          AppErrorCode.unknownResult => FormOutcome.unknownResult,
          AppErrorCode.sessionExpired => FormOutcome.sessionExpired,
          _ => FormOutcome.failed,
        },
      ),
    );
  }
}
