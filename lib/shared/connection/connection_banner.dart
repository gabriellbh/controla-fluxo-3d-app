import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../components/components.dart';
import 'connection_status_cubit.dart';

/// Faixa de sem conexão, abaixo do cabeçalho (RF-M003-19).
class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({this.form = false, this.offline = false, super.key});

  final bool form;

  /// Outro motivo para avisar, além da conexão atual.
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final disconnected =
        context.watch<ConnectionStatusCubit?>()?.state ?? false;
    if (!disconnected && !offline) return const SizedBox.shrink();
    return CfNote(
      kind: CfNoteKind.offline,
      title: 'Sem conexão.',
      message: form
          ? 'Para salvar, conecte o aparelho.'
          : 'Os dados podem estar desatualizados.',
      fullWidth: true,
    );
  }
}
