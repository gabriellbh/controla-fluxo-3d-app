import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_icons.dart';
import '../../../shared/components/components.dart';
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
    Widget retry() => CfButton(
      label: 'Tentar novamente',
      onPressed: context.read<ConnectionCubit>().check,
    );

    return BlocBuilder<ConnectionCubit, ConnectionStatus>(
      builder: (context, status) => switch (status) {
        ConnectionStatus.checking => const StatusLayout(
          title: 'Controla Fluxo 3D',
          busy: true,
        ),
        ConnectionStatus.connected => StatusLayout(
          icon: AppIcons.done,
          title: 'Conectado',
          lines: [
            isProduction ? 'Produção' : 'Desenvolvimento',
            if (!isProduction) serverUrl,
          ],
        ),
        ConnectionStatus.unavailable => StatusLayout(
          icon: AppIcons.database,
          title: 'Não foi possível conectar ao banco de dados',
          lines: const [
            'Se continuar, peça ao administrador para verificar se o projeto '
                'do Supabase está pausado.',
          ],
          actions: [retry()],
        ),
        ConnectionStatus.outdated => StatusLayout(
          icon: AppIcons.databaseOutdated,
          title: 'O banco de dados precisa ser atualizado',
          lines: const [
            'Fale com o administrador. As outras áreas do aplicativo '
                'continuam funcionando.',
          ],
          actions: [
            retry(),
            CfButton(
              label: 'Voltar',
              variant: CfButtonVariant.text,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      },
    );
  }
}
