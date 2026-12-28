import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../components/components.dart';
import '../connection/connection_banner.dart';
import '../connection/resume_refresher.dart';
import 'paged_list_cubit.dart';

/// Desenha cada situação da lista (§5 da spec 003), com puxar para atualizar.
/// Rola com o controller da aba.
class PagedListView<T, F extends ListFilters> extends StatelessWidget {
  const PagedListView({
    required this.cubit,
    required this.itemBuilder,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.emptyFilteredTitle,
    required this.errorTitle,
    this.header,
    this.createLabel,
    this.onCreate,
    super.key,
  });

  final PagedListCubit<T, F> cubit;
  final Widget Function(BuildContext context, T item) itemBuilder;

  /// Busca e filtros; rolam com a lista.
  final Widget? header;
  final String emptyTitle;
  final String emptyMessage;
  final String? createLabel;
  final VoidCallback? onCreate;

  /// Como "Nenhum material com esses filtros".
  final String emptyFilteredTitle;

  /// Como "Não foi possível carregar os materiais".
  final String errorTitle;

  static const _refreshLabel = 'Atualizar';

  /// Puxar é um gesto: cada linha leva a mesma ação para o leitor de tela
  /// (RNF-M003-03).
  Widget _row(Widget child) => MergeSemantics(
    child: Semantics(
      customSemanticsActions: {
        const CustomSemanticsAction(label: _refreshLabel): cubit.refresh,
      },
      child: child,
    ),
  );

  /// Sem linhas, um botão que só o leitor de tela encontra.
  Widget _refreshButton() => Semantics(
    button: true,
    label: _refreshLabel,
    onTap: cubit.refresh,
    child: const SizedBox(height: AppSizes.touch, child: SizedBox.expand()),
  );

  @override
  Widget build(BuildContext context) => BlocBuilder(
    bloc: cubit,
    builder: (context, PagedListState<T, F> state) => RefreshOnResume(
      onRefresh: cubit.reload,
      child: Column(
        children: [
          const ConnectionBanner(),
          Expanded(child: _list(context, state)),
        ],
      ),
    ),
  );

  Widget _list(BuildContext context, PagedListState<T, F> state) =>
      RefreshIndicator(
        onRefresh: cubit.refresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (header != null)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                sliver: SliverToBoxAdapter(child: header),
              ),
            if (state.stale)
              SliverToBoxAdapter(
                child: CfNote(
                  kind: CfNoteKind.info,
                  message: 'Há mudanças nesta lista.',
                  actionLabel: 'Atualizar',
                  onAction: cubit.refresh,
                  fullWidth: true,
                ),
              ),
            // Falha ao atualizar com itens na tela: eles ficam.
            if (state.status == ListStatus.failed && state.items.isNotEmpty)
              SliverToBoxAdapter(
                child: CfNote(
                  kind: CfNoteKind.error,
                  message: '$errorTitle.',
                  actionLabel: 'Tentar novamente',
                  onAction: cubit.refresh,
                  fullWidth: true,
                ),
              ),
            if (state.items.isNotEmpty)
              SliverPadding(
                padding: AppSpacing.screen,
                sliver: SliverList.builder(
                  itemCount: state.items.length + 1,
                  itemBuilder: (context, index) => index < state.items.length
                      ? _row(itemBuilder(context, state.items[index]))
                      : _more(state),
                ),
              )
            else ...[
              SliverToBoxAdapter(child: _placeholder(state)),
              if (state.status != ListStatus.loading)
                SliverToBoxAdapter(child: _refreshButton()),
            ],
          ],
        ),
      );

  Widget _placeholder(PagedListState<T, F> state) => switch (state.status) {
    ListStatus.loading || ListStatus.refreshing => const _Skeleton(),
    ListStatus.failed => CfEmptyState(
      icon: AppIcons.error,
      title: errorTitle,
      message: 'Verifique sua conexão e tente de novo.',
      actions: [CfButton(label: 'Tentar novamente', onPressed: cubit.load)],
    ),
    ListStatus.ready when state.isFiltered => CfEmptyState(
      icon: AppIcons.search,
      title: emptyFilteredTitle,
      message: '${_summary(state)}. Tire um filtro para ver mais.',
      actions: [
        CfButton(
          label: 'Limpar filtros',
          variant: CfButtonVariant.secondary,
          onPressed: cubit.clearFilters,
        ),
      ],
    ),
    ListStatus.ready => CfEmptyState(
      icon: AppIcons.products,
      title: emptyTitle,
      message: emptyMessage,
      actions: [
        if (createLabel != null)
          CfButton(label: createLabel!, onPressed: onCreate),
      ],
    ),
  };

  String _summary(PagedListState<T, F> state) {
    final parts = [
      if (state.filters.activeCount > 0) state.filters.summary,
      if (state.search.isNotEmpty) 'busca por “${state.search}”',
    ].join(', ');
    return parts[0].toUpperCase() + parts.substring(1);
  }

  /// Fim da lista: construído só quando chega perto da tela.
  Widget _more(PagedListState<T, F> state) {
    if (state.moreStatus == MoreStatus.failed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: CfNote(
          kind: CfNoteKind.error,
          message: 'Não foi possível carregar mais.',
          actionLabel: 'Tentar novamente',
          onAction: cubit.loadMore,
        ),
      );
    }
    if (!state.hasMore) return const SizedBox(height: AppSpacing.xl);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!cubit.isClosed) cubit.loadMore();
    });
    return const _Skeleton(rows: 1);
  }
}

/// Blocos cinza no lugar das linhas.
class _Skeleton extends StatelessWidget {
  const _Skeleton({this.rows = 6});

  final int rows;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Carregando',
    child: Padding(
      padding: AppSpacing.screen,
      child: Column(
        children: [
          for (var i = 0; i < rows; i++)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Column(
                spacing: AppSpacing.sm,
                children: [
                  CfSkeleton(widthFactor: 0.5),
                  CfSkeleton(widthFactor: 0.65),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
