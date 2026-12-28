import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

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
import 'dev_tools.dart';
import 'gallery/component_gallery_page.dart';
import 'login_gate.dart';
import 'more/more_page.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const login = '/login';
  static const more = '/more';
  static const password = '/account/password';
  static const gallery = '/dev/gallery';
}

/// Para onde o estado da sessão manda quem está em [location].
String? _redirect(SessionState state, String location) => switch (state) {
  SessionChecking() => location == Routes.splash ? null : Routes.splash,
  SessionSignedOut() => location == Routes.login ? null : Routes.login,
  // Até a spec 003, o início é "Mais".
  SessionSignedIn() =>
    const ['/', Routes.splash, Routes.login].contains(location)
        ? Routes.more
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
}) => GoRouter(
  initialLocation: Routes.splash,
  refreshListenable: _Changes(session.stream),
  redirect: (context, state) => _redirect(session.state, state.matchedLocation),
  routes: [
    if (devTools)
      GoRoute(
        path: Routes.gallery,
        builder: (context, state) => const ComponentGalleryPage(),
      ),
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
    GoRoute(
      path: Routes.more,
      builder: (context, state) => _PerAccount(
        child: MorePage(forms: forms, passwordRoute: Routes.password),
      ),
    ),
    GoRoute(
      path: Routes.password,
      pageBuilder: (context, state) => MaterialPage(
        key: state.pageKey,
        fullscreenDialog: true,
        child: _PerAccount(
          child: BlocProvider(
            create: (_) => ChangePasswordCubit(auth),
            child: ChangePasswordPage(forms: forms),
          ),
        ),
      ),
    ),
  ],
);

/// Outra conta recria a tela, e os BLoCs dela morrem com a anterior
/// (RN-M002-03).
class _PerAccount extends StatelessWidget {
  const _PerAccount({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => BlocBuilder<SessionCubit, SessionState>(
    // Sem conta, a tela está de saída: não há o que recriar.
    buildWhen: (before, after) =>
        after.account != null && after.account?.id != before.account?.id,
    builder: (context, state) =>
        KeyedSubtree(key: ValueKey(state.account?.id), child: child),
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
