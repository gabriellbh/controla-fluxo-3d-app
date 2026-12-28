import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/open_forms.dart';
import '../../features/auth/presentation/session_cubit.dart';

/// "Mais", só com a conta: as áreas chegam na spec 003.
class MorePage extends StatelessWidget {
  const MorePage({required this.forms, required this.passwordRoute, super.key});

  final OpenForms forms;
  final String passwordRoute;

  /// Só pergunta se houver algo a perder (RF-M002-05).
  Future<void> _signOut(BuildContext context) async {
    final session = context.read<SessionCubit>();
    if (forms.hasDirty) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Sair da conta?'),
          content: const Text('O que você digitou será perdido.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Continuar na conta'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sair e descartar'),
            ),
          ],
        ),
      );
      if (leave != true) return;
    }
    await session.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final danger = Theme.of(context).colorScheme.error;
    final session = context.watch<SessionCubit>().state;
    final account = session.account;
    final offline = session is SessionSignedIn && !session.verified;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Mais', style: text.headlineSmall),
            ),
            const SizedBox(height: 16),
            if (offline) const _OfflineBanner(),
            if (account != null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (account.name case final name?)
                      Text(name, style: text.titleMedium),
                    Text(account.email, style: text.bodyMedium),
                  ],
                ),
              ),
            ListTile(
              leading: const Icon(Icons.key_outlined),
              title: const Text('Trocar senha'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(passwordRoute),
            ),
            const Divider(),
            ListTile(
              leading: Icon(Icons.logout, color: danger),
              title: Text('Sair', style: TextStyle(color: danger)),
              onTap: () => _signOut(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.wifi_off),
            SizedBox(width: 12),
            Expanded(
              child: Text('Sem conexão. Os dados podem estar desatualizados.'),
            ),
          ],
        ),
      ),
    ),
  );
}
