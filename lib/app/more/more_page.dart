import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/open_forms.dart';
import '../../features/auth/presentation/session_cubit.dart';
import '../../shared/components/components.dart';
import '../area_routes.dart';
import '../areas.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_icons.dart';
import '../theme/app_typography.dart';

/// Áreas fora da barra e a conta (RF-M003-01).
class MorePage extends StatelessWidget {
  const MorePage({required this.forms, required this.areas, super.key});

  final OpenForms forms;
  final List<AppArea> areas;

  /// Só pergunta se houver algo a perder (RF-M002-05).
  Future<void> _signOut(BuildContext context) async {
    final session = context.read<SessionCubit>();
    if (forms.hasDirty) {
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
            if (offline)
              const CfNote(
                kind: CfNoteKind.offline,
                title: 'Sem conexão.',
                message: 'Os dados podem estar desatualizados.',
                fullWidth: true,
              ),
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
