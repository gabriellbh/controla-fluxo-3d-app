import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'connection_cubit.dart';
import 'status_layout.dart';

class ConnectionPage extends StatelessWidget {
  const ConnectionPage({
    required this.isProduction,
    required this.serverUrl,
    super.key,
  });

  final bool isProduction;

  /// Só aparece no desenvolvimento.
  final String serverUrl;

  @override
  Widget build(BuildContext context) {
    Widget retry() => FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      ),
      onPressed: context.read<ConnectionCubit>().check,
      child: const Text('Tentar novamente'),
    );

    return BlocBuilder<ConnectionCubit, ConnectionStatus>(
      builder: (context, status) => switch (status) {
        ConnectionStatus.checking => const StatusLayout(
          title: 'Controla Fluxo 3D',
          busy: true,
        ),
        ConnectionStatus.connected => StatusLayout(
          icon: Icons.check_circle_outline,
          title: 'Conectado',
          lines: [
            isProduction ? 'Produção' : 'Desenvolvimento',
            if (!isProduction) serverUrl,
          ],
        ),
        ConnectionStatus.unavailable => StatusLayout(
          icon: Icons.storage,
          title: 'Não foi possível conectar ao banco de dados',
          lines: const [
            'Se continuar, peça ao administrador para verificar se o projeto '
                'do Supabase está pausado.',
          ],
          actions: [retry()],
        ),
        ConnectionStatus.outdated => StatusLayout(
          icon: Icons.settings_backup_restore,
          title: 'O banco de dados precisa ser atualizado',
          lines: const [
            'Fale com o administrador. As outras áreas do aplicativo '
                'continuam funcionando.',
          ],
          actions: [
            retry(),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('Voltar'),
            ),
          ],
        ),
      },
    );
  }
}
