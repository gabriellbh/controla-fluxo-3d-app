import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/session_cubit.dart';

const _title = 'Controla Fluxo 3D';

/// Tema provisório (padrão do Material): o do design chega na spec 003.
class App extends StatefulWidget {
  const App({required this.router, required this.session, super.key});

  final GoRouter router;
  final SessionCubit session;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AppLifecycleListener _lifecycle;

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
  Widget build(BuildContext context) => BlocProvider.value(
    value: widget.session,
    child: MaterialApp.router(title: _title, routerConfig: widget.router),
  );
}

/// Aplicativo gerado com a configuração errada: não conecta a nada.
class InvalidConfigApp extends StatelessWidget {
  const InvalidConfigApp({required this.home, super.key});

  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(title: _title, home: home);
}
