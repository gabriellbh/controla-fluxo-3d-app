import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/records.dart';
import '../shared/forms/missing_record.dart';
import 'per_account.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const login = '/login';
  static const more = '/more';
  static const password = '/account/password';
  static const gallery = '/dev/gallery';
}

/// Tela dentro da aba.
GoRoute pageRoute({
  required String path,
  required GoRouterWidgetBuilder builder,
  List<RouteBase> routes = const [],
}) => GoRoute(
  path: path,
  builder: (context, state) =>
      PerAccount(child: Builder(builder: (context) => builder(context, state))),
  routes: routes,
);

/// Detalhe em `:id`. Um `id` que não é UUID abre a tela de registro
/// inexistente, sem consultar o banco (RF-M003-05).
GoRoute recordRoute({
  required String missingTitle,
  required String backLabel,
  required String listPath,
  required Widget Function(BuildContext context, String id) builder,
  List<RouteBase> routes = const [],
}) => pageRoute(
  path: ':id',
  routes: routes,
  builder: (context, state) {
    final id = state.pathParameters['id']!;
    return isRecordId(id)
        ? builder(context, id)
        : MissingRecordScreen(
            title: missingTitle,
            backLabel: backLabel,
            onBack: () => context.go(listPath),
          );
  },
);

/// Formulário em tela cheia, acima da barra (RF-M003-04).
GoRoute formRoute(
  GlobalKey<NavigatorState> root, {
  required String path,
  required GoRouterWidgetBuilder builder,
}) => GoRoute(
  path: path,
  parentNavigatorKey: root,
  pageBuilder: (context, state) => MaterialPage(
    key: state.pageKey,
    fullscreenDialog: true,
    child: PerAccount(
      child: Builder(builder: (context) => builder(context, state)),
    ),
  ),
);
