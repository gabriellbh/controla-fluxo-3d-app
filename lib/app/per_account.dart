import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/auth/presentation/session_cubit.dart';

/// Outra conta recria a tela, e os BLoCs dela morrem com a anterior
/// (RN-M002-03).
class PerAccount extends StatelessWidget {
  const PerAccount({required this.child, super.key});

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
