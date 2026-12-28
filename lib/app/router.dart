import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/draft_store.dart';
import '../core/open_forms.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/domain/check_access.dart';
import '../features/auth/presentation/login/login_cubit.dart';
import '../features/auth/presentation/login/login_page.dart';
import '../features/auth/presentation/password/change_password_cubit.dart';
import '../features/auth/presentation/password/change_password_page.dart';
import '../features/auth/presentation/session_cubit.dart';
import '../features/auth/presentation/splash_page.dart';
import '../features/connection/domain/connection_repository.dart';
import '../shared/components/cf_nav_bar.dart';
import 'area_routes.dart';
import 'areas.dart';
import 'login_gate.dart';
import 'more/more_page.dart';
import 'not_found_page.dart';
import 'per_account.dart';
import 'shell/app_shell.dart';
import 'theme/app_icons.dart';

export 'area_routes.dart' show Routes;

/// Para onde o estado da sessão manda quem está em [location].
String? _redirect(SessionState state, String location, String home) =>
    switch (state) {
      SessionChecking() => location == Routes.splash ? null : Routes.splash,
      SessionSignedOut() => location == Routes.login ? null : Routes.login,
      // Até a M012, o início é a primeira aba (RF-M003-06).
      SessionSignedIn() =>
        const ['/', Routes.splash, Routes.login].contains(location)
            ? home
            : null,
      // A tela continua montada; a senha é pedida sobre ela.
      SessionExpiredState() => null,
    };

GoRouter buildRouter({
  required SessionCubit session,
  required AuthRepository auth,
  required OpenForms forms,
  required ConnectionRepository connection,
  required bool isProduction,
  required String serverUrl,
  List<AppArea> areas = const [],
  DraftStore? drafts,
}) {
  final root = GlobalKey<NavigatorState>();
  final tabAreas = areas.where((a) => a.place == AreaPlace.tab).toList();
  final moreAreas = areas.where((a) => a.place == AreaPlace.more).toList();

  ShellTab tab(String path, IconData icon, String label) => (
    path: path,
    item: CfNavItem(icon: icon, label: label),
    navigator: GlobalKey<NavigatorState>(),
    root: GlobalKey<TabRootState>(),
  );
  final tabs = [
    for (final area in tabAreas) tab(area.path, area.icon, area.label),
    tab(Routes.more, AppIcons.more, 'Mais'),
  ];

  // O `TabRoot` tem `GlobalKey` e fica por fora do `PerAccount`: por dentro, a
  // chave levaria a tela da conta anterior para a nova.
  GoRoute tabRoot(
    int index,
    Widget Function(BuildContext context) page, [
    List<RouteBase> routes = const [],
  ]) => GoRoute(
    path: tabs[index].path,
    builder: (context, state) => TabRoot(
      key: tabs[index].root,
      child: PerAccount(child: Builder(builder: page)),
    ),
    routes: routes,
  );

  List<RouteBase> subRoutes(AppArea area) =>
      area.routes?.call(root) ?? const [];

  StatefulShellBranch branch(int index, List<RouteBase> routes) =>
      StatefulShellBranch(
        navigatorKey: tabs[index].navigator,
        initialLocation: tabs[index].path,
        routes: routes,
      );

  return GoRouter(
    navigatorKey: root,
    initialLocation: Routes.splash,
    refreshListenable: _Changes(session.stream),
    redirect: (context, state) =>
        _redirect(session.state, state.matchedLocation, tabs.first.path),
    errorBuilder: (context, state) =>
        NotFoundPage(onBack: () => context.go('/')),
    routes: [
      // O `redirect` acima decide para onde `/` leva.
      GoRoute(path: '/', builder: (context, state) => const SplashPage()),
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: Routes.login,
        builder: (context, state) => LoginGate(
          repository: connection,
          isProduction: isProduction,
          serverUrl: serverUrl,
          child: BlocProvider(
            create: (_) => LoginCubit(
              repository: auth,
              checkAccess: CheckAccess(auth),
              onEntered: session.enter,
            ),
            child: const LoginPage(),
          ),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell, tabs: tabs),
        branches: [
          for (final (index, area) in tabAreas.indexed)
            branch(index, [tabRoot(index, area.builder, subRoutes(area))]),
          branch(tabs.length - 1, [
            tabRoot(
              tabs.length - 1,
              (context) =>
                  MorePage(forms: forms, areas: moreAreas, drafts: drafts),
            ),
            for (final area in moreAreas)
              pageRoute(
                path: area.path,
                builder: (context, state) => area.builder(context),
                routes: subRoutes(area),
              ),
          ]),
        ],
      ),
      GoRoute(
        path: Routes.password,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: PerAccount(
            child: BlocProvider(
              create: (_) => ChangePasswordCubit(auth),
              child: ChangePasswordPage(forms: forms),
            ),
          ),
        ),
      ),
    ],
  );
}

class _Changes extends ChangeNotifier {
  _Changes(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
