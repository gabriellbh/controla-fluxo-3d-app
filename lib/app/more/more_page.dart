import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/draft_store.dart';
import '../../core/open_forms.dart';
import '../../features/auth/presentation/session_cubit.dart';
import '../../shared/components/components.dart';
import '../../shared/connection/connection_banner.dart';
import '../area_routes.dart';
import '../areas.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_icons.dart';
import '../theme/app_typography.dart';

/// Áreas fora da barra e a conta (RF-M003-01).
class MorePage extends StatelessWidget {
  const MorePage({
    required this.forms,
    required this.areas,
    this.drafts,
    super.key,
  });

  final OpenForms forms;
  final List<AppArea> areas;
  final DraftStore? drafts;

  /// Falha ao consultar não prende a pessoa na conta.
  Future<List<DraftKind>> _saved(String? account) async {
    final store = drafts;
    if (store == null || account == null) return const [];
    try {
      return [
        for (final kind in DraftKind.values)
          if (await store.exists(account, kind)) kind,
      ];
    } on Object {
      return const [];
    }
  }

  Future<bool> _leaveDrafts(BuildContext context, List<DraftKind> kinds) async {
    final names = [
      for (final kind in kinds)
        switch (kind) {
          DraftKind.simulation => 'de simulação',
          DraftKind.sale => 'de venda',
        },
    ].join(' e ');
    final one = kinds.length == 1;
    final leave = await showCfDialog<bool>(
      context,
      title: 'Sair da conta?',
      content: Text(
        one
            ? 'Você tem um rascunho $names. Ele é apagado deste aparelho ao '
                  'sair.'
            : 'Você tem rascunhos $names. Eles são apagados deste aparelho ao '
                  'sair.',
      ),
      actions: (dialog) => [
        CfButton(
          label: one
              ? 'Sair e apagar o rascunho'
              : 'Sair e apagar os rascunhos',
          variant: CfButtonVariant.danger,
          onPressed: () => Navigator.pop(dialog, true),
        ),
        CfButton(
          label: 'Continuar na conta',
          variant: CfButtonVariant.secondary,
          onPressed: () => Navigator.pop(dialog, false),
        ),
      ],
    );
    return leave ?? false;
  }

  /// Só pergunta se houver algo a perder (RF-M002-05, RN-M003-06).
  Future<void> _signOut(BuildContext context) async {
    final session = context.read<SessionCubit>();
    final saved = await _saved(session.state.account?.id);
    if (!context.mounted) return;
    if (saved.isNotEmpty) {
      if (!await _leaveDrafts(context, saved)) return;
    } else if (forms.hasDirty) {
      final leave = await showCfConfirm(
        context,
        title: 'Sair da conta?',
        message: 'O que você digitou será perdido.',
        confirmLabel: 'Sair e descartar',
        cancelLabel: 'Continuar na conta',
        kind: CfConfirmKind.discard,
      );
      if (!leave) return;
    }
    await session.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final session = context.watch<SessionCubit>().state;
    final account = session.account;
    final offline = session is SessionSignedIn && !session.verified;

    Widget icon(IconData data, [Color? color]) =>
        Icon(data, size: AppSizes.icon, color: color ?? c.text);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          children: [
            const CfTabHeader(title: 'Mais'),
            ConnectionBanner(offline: offline),
            Padding(
              padding: AppSpacing.screen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final area in areas)
                    CfListRow(
                      title: area.label,
                      leading: icon(area.icon),
                      details: area.summary == null
                          ? null
                          : DefaultTextStyle.merge(
                              style: AppText.support.copyWith(
                                color: c.textSecondary,
                              ),
                              child: Builder(builder: area.summary!),
                            ),
                      showChevron: true,
                      onTap: () => context.push(area.path),
                    ),
                  if (account != null)
                    Padding(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.xl,
                        bottom: AppSpacing.sm,
                      ),
                      child: MergeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (account.name case final name?)
                              Text(
                                name,
                                style: AppText.bodyStrong.copyWith(
                                  color: c.text,
                                ),
                              ),
                            Text(
                              account.email,
                              style: AppText.support.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  CfListRow(
                    title: 'Trocar senha',
                    leading: icon(AppIcons.password),
                    showChevron: true,
                    onTap: () => context.push(Routes.password),
                  ),
                  CfListRow(
                    title: 'Sair',
                    leading: icon(AppIcons.signOut, c.loss),
                    danger: true,
                    onTap: () => _signOut(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
