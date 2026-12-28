import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';
import '../components/components.dart';
import '../connection/connection_banner.dart';
import '../connection/resume_refresher.dart';
import 'missing_record.dart';
import 'record_detail_cubit.dart';

/// Desenha cada situação de um detalhe, com puxar para atualizar.
class RecordDetailScaffold<T> extends StatelessWidget {
  const RecordDetailScaffold({
    required this.cubit,
    required this.title,
    required this.errorTitle,
    required this.missingTitle,
    required this.backLabel,
    required this.onBack,
    required this.builder,
    this.actions = const [],
    this.titleOf,
    super.key,
  });

  final RecordDetailCubit<T> cubit;
  final String title;

  /// Título que vem do registro; [title] vale enquanto ele não chega.
  final String Function(T record)? titleOf;

  /// Como "Não foi possível carregar o material".
  final String errorTitle;
  final String missingTitle;
  final String backLabel;

  /// Volta à lista quando o registro não existe.
  final VoidCallback onBack;
  final List<Widget> Function(BuildContext context, T record) builder;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => BlocBuilder(
    bloc: cubit,
    builder: (context, RecordDetailState<T> state) {
      if (state.status == DetailStatus.missing) {
        return MissingRecordScreen(
          title: missingTitle,
          backLabel: backLabel,
          onBack: onBack,
        );
      }
      final record = state.record;
      return RefreshOnResume(
        onRefresh: cubit.refresh,
        child: Scaffold(
          appBar: AppBar(
            title: AppMaxTextScale(
              max: AppTextScale.header,
              child: Text(
                record == null ? title : titleOf?.call(record) ?? title,
              ),
            ),
            actions: record == null ? null : actions,
          ),
          body: Column(
            children: [
              const ConnectionBanner(),
              Expanded(child: _content(context, state)),
            ],
          ),
        ),
      );
    },
  );

  Widget _content(BuildContext context, RecordDetailState<T> state) {
    final record = state.record;
    return RefreshIndicator(
      onRefresh: cubit.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (record != null) ...[
            if (state.status == DetailStatus.failed)
              CfNote(
                kind: CfNoteKind.error,
                message: '$errorTitle.',
                actionLabel: 'Tentar novamente',
                onAction: cubit.refresh,
              ),
            ...builder(context, record),
          ] else if (state.status == DetailStatus.failed)
            CfEmptyState(
              icon: AppIcons.error,
              title: errorTitle,
              message: 'Verifique sua conexão e tente de novo.',
              actions: [
                CfButton(label: 'Tentar novamente', onPressed: cubit.refresh),
              ],
            )
          else
            Semantics(
              label: 'Carregando',
              child: const Column(
                spacing: AppSpacing.md,
                children: [
                  CfSkeleton(widthFactor: 0.4),
                  CfSkeleton(widthFactor: 0.7, height: AppSizes.control),
                  CfSkeleton(),
                  CfSkeleton(),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
