import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/records.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../domain/category.dart';
import '../products_area.dart';
import 'category_dialog.dart';

String _count(int count) => switch (count) {
  0 => 'Nenhum produto',
  1 => '1 produto',
  _ => '$count produtos',
};

String _consequence(int count) => switch (count) {
  0 => 'Isso não pode ser desfeito.',
  1 => '1 produto ficará sem categoria.',
  _ => '$count produtos ficarão sem categoria.',
};

/// Criar, renomear e excluir categorias (RF-M010-07).
class CategoryListPage extends StatefulWidget {
  const CategoryListPage({required this.deps, super.key});

  final ProductsDeps deps;

  @override
  State<CategoryListPage> createState() => _CategoryListPageState();
}

class _CategoryListPageState extends State<CategoryListPage> {
  late final _cubit = RecordDetailCubit<List<Category>>(
    read: widget.deps.categories.list,
    id: '',
  )..refresh();
  final _changes = <StreamSubscription<RecordChange>>[];
  String? _error;

  @override
  void initState() {
    super.initState();
    // A contagem muda com os produtos.
    for (final entity in const ['productCategory', 'product']) {
      _changes.add(
        widget.deps.changes.of(entity).listen((_) => _cubit.refresh()),
      );
    }
  }

  @override
  void dispose() {
    for (final subscription in _changes) {
      unawaited(subscription.cancel());
    }
    _cubit.close();
    super.dispose();
  }

  Future<void> _edit([Category? category]) async {
    final id = await showCategoryDialog(
      context,
      categories: widget.deps.categories,
      category: category,
    );
    if (!mounted) return;
    setState(() => _error = null);
    if (id != null) {
      _toast(category == null ? 'Categoria criada.' : 'Categoria renomeada.');
    }
    // Também depois de um conflito.
    await _cubit.refresh();
  }

  void _toast(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _remove(Category category) async {
    final confirmed = await showCfConfirm(
      context,
      title: 'Excluir a categoria ${category.name}?',
      message: _consequence(category.productCount),
      confirmLabel: 'Excluir categoria',
      cancelLabel: 'Manter',
      kind: CfConfirmKind.destructive,
    );
    if (!confirmed || !mounted) return;
    setState(() => _error = null);
    try {
      await widget.deps.categories.remove(category.id);
      if (mounted) _toast('Categoria excluída.');
    } on AppError catch (cause) {
      if (!mounted) return;
      setState(
        () => _error = cause.code == AppErrorCode.notFound
            ? 'Este registro foi excluído.'
            : cause.message,
      );
    }
    if (mounted) await _cubit.refresh();
  }

  Widget _row(Category category) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: AppText.bodyStrong.copyWith(color: c.text),
                    ),
                    Text(
                      _count(category.productCount),
                      style: AppText.support.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: () => _edit(category),
              tooltip: 'Renomear ${category.name}',
              icon: const Icon(AppIcons.adjusted),
            ),
            IconButton(
              onPressed: () => _remove(category),
              tooltip: 'Excluir ${category.name}',
              color: c.loss,
              icon: const Icon(AppIcons.delete),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(RecordDetailState<List<Category>> state) {
    final items = state.record;
    if (items == null) {
      return [
        if (state.status == DetailStatus.failed)
          CfEmptyState(
            icon: AppIcons.error,
            title: 'Não foi possível carregar as categorias',
            message: 'Verifique sua conexão e tente de novo.',
            actions: [
              CfButton(label: 'Tentar novamente', onPressed: _cubit.refresh),
            ],
          )
        else
          Semantics(label: 'Carregando', child: const CfSkeleton()),
      ];
    }
    return [
      if (_error case final error?)
        CfNote(kind: CfNoteKind.error, message: error),
      if (items.isEmpty)
        CfEmptyState(
          icon: AppIcons.products,
          title: 'Nenhuma categoria cadastrada',
          message: 'As categorias ajudam a filtrar os produtos.',
          actions: [CfButton(label: 'Nova categoria', onPressed: _edit)],
        )
      else
        for (final category in items) _row(category),
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const AppMaxTextScale(
        max: AppTextScale.header,
        child: Text('Categorias'),
      ),
      actions: [
        IconButton(
          onPressed: _edit,
          tooltip: 'Nova categoria',
          icon: const Icon(AppIcons.add),
        ),
      ],
    ),
    body: BlocBuilder(
      bloc: _cubit,
      builder: (context, RecordDetailState<List<Category>> state) =>
          RefreshIndicator(
            onRefresh: _cubit.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              children: _content(state),
            ),
          ),
    ),
  );
}
