import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/domain/auth_repository.dart';
import '../features/auth/domain/check_access.dart';
import '../features/auth/presentation/session_cubit.dart';
import '../features/auth/presentation/session_expired/reauth_cubit.dart';
import '../features/auth/presentation/session_expired/session_expired_sheet.dart';
import '../shared/connection/connection_status_cubit.dart';
import 'localization.dart';
import 'theme/app_theme.dart';

const _title = 'Controla Fluxo 3D';

class App extends StatefulWidget {
  const App({
    required this.router,
    required this.session,
    required this.auth,
    this.connectionStatus,
    super.key,
  });

  final GoRouter router;
  final SessionCubit session;
  final AuthRepository auth;

  /// Ausente nos testes que não tratam de conexão.
  final ConnectionStatusCubit? connectionStatus;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AppLifecycleListener _lifecycle;
  bool _asking = false;

  /// Sobre a tela atual, uma folha por vez.
  Future<void> _askPassword(SessionExpiredState state) async {
    final navigator = widget.router.routerDelegate.navigatorKey.currentContext;
    if (_asking || navigator == null) return;
    _asking = true;
    await showSessionExpiredSheet(
      navigator,
      create: () => ReauthCubit(
        account: state.account,
        repository: widget.auth,
        checkAccess: CheckAccess(widget.auth),
        onEntered: widget.session.enter,
        onRevoked: widget.session.revoke,
        onOtherAccount: widget.session.signOut,
      ),
    );
    _asking = false;
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: widget.session.resumed);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = BlocProvider.value(
      value: widget.session,
      child: BlocListener<SessionCubit, SessionState>(
        listener: (context, state) {
          if (state is SessionExpiredState) _askPassword(state);
        },
        child: MaterialApp.router(
          title: _title,
          theme: buildAppTheme(),
          locale: appLocale,
          supportedLocales: const [appLocale],
          localizationsDelegates: appLocalizationsDelegates,
          routerConfig: widget.router,
        ),
      ),
    );
    final connection = widget.connectionStatus;
    return connection == null
        ? app
        : BlocProvider.value(value: connection, child: app);
  }
}

/// Aplicativo gerado com a configuração errada: não conecta a nada.
class InvalidConfigApp extends StatelessWidget {
  const InvalidConfigApp({required this.home, super.key});

  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: _title,
    theme: buildAppTheme(),
    locale: appLocale,
    supportedLocales: const [appLocale],
    localizationsDelegates: appLocalizationsDelegates,
    home: home,
  );
}
