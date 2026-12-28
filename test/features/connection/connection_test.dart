import 'package:bloc_test/bloc_test.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/features/connection/presentation/connection_cubit.dart';
import 'package:controla_fluxo_3d/features/connection/presentation/invalid_config_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'connection_fakes.dart';

void main() {
  for (final (code, status) in [
    (null, ConnectionStatus.connected),
    (AppErrorCode.unavailable, ConnectionStatus.unavailable),
    (AppErrorCode.unknown, ConnectionStatus.unavailable),
    (AppErrorCode.outdatedDatabase, ConnectionStatus.outdated),
  ]) {
    blocTest<ConnectionCubit, ConnectionStatus>(
      'RF-M001-09: ${code?.name ?? 'resposta'} vira ${status.name}',
      build: () => ConnectionCubit(FakeConnectionRepository([code])),
      act: (cubit) => cubit.check(),
      expect: () => [ConnectionStatus.checking, status],
    );
  }

  Future<void> open(WidgetTester tester, Widget page) async {
    await tester.pumpWidget(MaterialApp(home: page));
    await tester.pump();
  }

  testWidgets('RF-M001-09: verificando mostra o nome e o andamento', (
    tester,
  ) async {
    await open(tester, connectionPage(FakeConnectionRepository()));
    expect(find.text('Controla Fluxo 3D'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('RF-M001-07: conectado no desenvolvimento mostra o endereço', (
    tester,
  ) async {
    await open(tester, connectionPage(FakeConnectionRepository([null])));
    expect(find.text('Conectado'), findsOneWidget);
    expect(find.text('Desenvolvimento'), findsOneWidget);
    expect(find.text('http://127.0.0.1:54321'), findsOneWidget);
  });

  testWidgets('RF-M001-07: conectado na produção não mostra o endereço', (
    tester,
  ) async {
    await open(
      tester,
      connectionPage(FakeConnectionRepository([null]), prod: true),
    );
    expect(find.text('Produção'), findsOneWidget);
    expect(find.textContaining('127.0.0.1'), findsNothing);
  });

  testWidgets('CA-M001-04: "Tentar novamente" reconecta', (tester) async {
    final repository = FakeConnectionRepository([
      AppErrorCode.unavailable,
      null,
    ]);
    await open(tester, connectionPage(repository));
    expect(
      find.text('Não foi possível conectar ao banco de dados'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tentar novamente'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Conectado'), findsOneWidget);
    expect(repository.calls, 2);
  });

  testWidgets('RF-M001-10: banco desatualizado tem as duas ações', (
    tester,
  ) async {
    await open(
      tester,
      connectionPage(FakeConnectionRepository([AppErrorCode.outdatedDatabase])),
    );
    expect(
      find.text('O banco de dados precisa ser atualizado'),
      findsOneWidget,
    );
    expect(find.text('Tentar novamente'), findsOneWidget);
    expect(find.text('Voltar'), findsOneWidget);
  });

  testWidgets('RF-M001-06: configuração inválida mostra o nome do valor', (
    tester,
  ) async {
    await open(tester, const InvalidConfigPage(variable: 'SUPABASE_URL'));
    expect(
      find.text('Este aplicativo foi gerado com a configuração errada.'),
      findsOneWidget,
    );
    expect(find.text('SUPABASE_URL'), findsOneWidget);
  });
}
