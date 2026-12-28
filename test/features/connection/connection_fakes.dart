import 'dart:async';

import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/connection/domain/connection_repository.dart';
import 'package:controla_fluxo_3d/features/connection/presentation/connection_cubit.dart';
import 'package:controla_fluxo_3d/features/connection/presentation/connection_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Responde conforme a fila; vazia, fica verificando.
class FakeConnectionRepository implements ConnectionRepository {
  FakeConnectionRepository([List<AppErrorCode?> answers = const []])
    : answers = [...answers];

  final List<AppErrorCode?> answers;
  int calls = 0;

  @override
  Future<void> check() {
    calls++;
    if (answers.isEmpty) return Completer<void>().future;
    final code = answers.removeAt(0);
    return code == null ? Future.value() : Future.error(AppError(code));
  }
}

Widget connectionPage(
  FakeConnectionRepository repository, {
  bool prod = false,
}) => BlocProvider(
  create: (_) => ConnectionCubit(repository)..check(),
  child: ConnectionPage(
    isProduction: prod,
    serverUrl: 'http://127.0.0.1:54321',
  ),
);
