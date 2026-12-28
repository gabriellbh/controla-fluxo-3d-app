import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

const _title = 'Controla Fluxo 3D';

/// Tema provisório (padrão do Material): o do design chega na spec 003.
class App extends StatelessWidget {
  const App({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) =>
      MaterialApp.router(title: _title, routerConfig: router);
}

/// Aplicativo gerado com a configuração errada: não conecta a nada.
class InvalidConfigApp extends StatelessWidget {
  const InvalidConfigApp({required this.home, super.key});

  final Widget home;

  @override
  Widget build(BuildContext context) => MaterialApp(title: _title, home: home);
}
