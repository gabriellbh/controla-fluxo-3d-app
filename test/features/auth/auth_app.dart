import 'package:controla_fluxo_3d/app/app.dart';
import 'package:controla_fluxo_3d/app/areas.dart';
import 'package:controla_fluxo_3d/app/router.dart';
import 'package:controla_fluxo_3d/core/draft_store.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/shared/connection/connection_status_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../connection/connection_fakes.dart';
import 'auth_fakes.dart';

/// O aplicativo inteiro, com o roteador real sobre repositórios falsos.
Future<GoRouter> pumpApp(
  WidgetTester tester,
  SessionHarness h, {
  bool start = true,
  List<AppErrorCode?> connection = const [null],
  List<AppArea> areas = const [],
  ConnectionStatusCubit? connectionStatus,
  DraftStore? drafts,
}) async {
  final router = buildRouter(
    session: h.cubit,
    auth: h.repository,
    forms: h.forms,
    connection: FakeConnectionRepository(connection),
    isProduction: false,
    serverUrl: 'http://127.0.0.1:54321',
    areas: areas,
    drafts: drafts,
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    App(
      router: router,
      session: h.cubit,
      auth: h.repository,
      connectionStatus: connectionStatus,
    ),
  );
  if (start) {
    await h.cubit.start();
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return router;
}
