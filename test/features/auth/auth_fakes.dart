import 'dart:async';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/open_forms.dart';
import 'package:controla_fluxo_3d/core/session_signals.dart';
import 'package:controla_fluxo_3d/features/auth/data/auth_datasource.dart';
import 'package:controla_fluxo_3d/features/auth/domain/account.dart';
import 'package:controla_fluxo_3d/features/auth/domain/auth_repository.dart';
import 'package:controla_fluxo_3d/features/auth/domain/check_access.dart';
import 'package:controla_fluxo_3d/features/auth/presentation/session_cubit.dart';
import 'package:flutter_test/flutter_test.dart' hide Fake;
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

const ana = Account(id: 'u1', email: 'ana@example.test', name: 'Ana');
const anaSession = Account(id: 'u1', email: 'ana@example.test');

class MockAuthDatasource extends Mock implements AuthDatasource {}

/// Cubit de sessão real sobre um repositório falso, já com Ana conectável.
class SessionHarness {
  SessionHarness() {
    when(repository.currentSession).thenReturn(anaSession);
    when(() => repository.events).thenAnswer((_) => events.stream);
    when(repository.signOut).thenAnswer((_) async {});
    profile('Ana');
  }

  final repository = MockAuthRepository();
  // Guarda o que chegar antes de o cubit escutar, como o cliente real.
  final events = StreamController<AuthEvent>();
  final signals = SessionSignals();
  final forms = OpenForms();
  int cleared = 0;

  late final cubit = SessionCubit(
    repository: repository,
    checkAccess: CheckAccess(repository),
    signals: signals,
    forms: forms,
    clearLocalData: () async => cleared++,
  );

  void profile(String? name) =>
      when(() => repository.findProfile(any())).thenAnswer((_) async => name);

  void offline() =>
      when(() => repository.findProfile(any()))
          .thenThrow(const AppError(AppErrorCode.unavailable));

  Future<void> start() async {
    await cubit.start();
    await pumpEventQueue();
  }

  Future<void> dispose() => cubit.close();
}
