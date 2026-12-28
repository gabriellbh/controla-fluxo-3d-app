import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/connection/domain/connection_repository.dart';
import '../features/connection/presentation/connection_cubit.dart';
import '../features/connection/presentation/connection_page.dart';

/// Sem sessão, confere o banco: fora do ar ou desatualizado cobre o login. O
/// que já foi digitado continua montado por baixo.
class LoginGate extends StatelessWidget {
  const LoginGate({
    required this.repository,
    required this.isProduction,
    required this.serverUrl,
    required this.child,
    super.key,
  });

  final ConnectionRepository repository;
  final bool isProduction;
  final String serverUrl;
  final Widget child;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ConnectionCubit(repository)..check(),
    child: BlocBuilder<ConnectionCubit, ConnectionStatus>(
      // Enquanto confere de novo, a tela atual continua.
      buildWhen: (_, status) => status != ConnectionStatus.checking,
      builder: (context, status) {
        final down =
            status == ConnectionStatus.unavailable ||
            status == ConnectionStatus.outdated;
        return IndexedStack(
          index: down ? 1 : 0,
          children: [
            child,
            if (down)
              ConnectionPage(isProduction: isProduction, serverUrl: serverUrl)
            else
              const SizedBox.shrink(),
          ],
        );
      },
    ),
  );
}
