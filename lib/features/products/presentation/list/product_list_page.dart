import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/lists/list_search_field.dart';
import '../../../../shared/lists/paged_list_cubit.dart';
import '../../../../shared/lists/paged_list_view.dart';
import '../../../pricing/domain/pricing.dart';
import '../../domain/category.dart';
import '../../domain/estimate.dart';
import '../../domain/product.dart';
import '../photo/product_thumbnail.dart';
import '../products_area.dart';
import 'product_filter_sheet.dart';

typedef ProductListCubit = PagedListCubit<ProductSummary, ProductFilters>;

class ProductListPage extends StatefulWidget {
  const ProductListPage({required this.deps, super.key});

  final ProductsDeps deps;

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  late final ProductListCubit _cubit = PagedListCubit(
    load: widget.deps.products.list,
    idOf: (product) => product.id,
    filters: const ProductFilters(),
    changes: widget.deps.changes,
    entity: 'product',
  )..load();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _filter() async {
    List<Category>? categories;
    try {
      categories = await widget.deps.categories.list();
    } on AppError {
      categories = null;
    }
    if (!mounted) return;
    final chosen = await showProductFilterSheet(
      context,
      current: _cubit.state.filters,
      categories: categories,
      onManage: () => context.push(ProductRoutes.categories),
    );
    if (chosen != null && !_cubit.isClosed) await _cubit.applyFilters(chosen);
  }

  Future<void> _sort() async {
    final current = _cubit.state.filters.sort;
    final chosen = await showCfActionSheet<ProductSort>(
      context,
      title: 'Ordenar por',
      actions: [
        for (final MapEntry(key: sort, value: label) in productSorts.entries)
          CfAction(
            value: sort,
            label: label,
            icon: sort == current ? AppIcons.check : AppIcons.sort,
          ),
      ],
    );
    if (chosen == null || chosen == current || _cubit.isClosed) return;
    await _cubit.applyFilters(withSort(_cubit.state.filters, chosen));
  }

  Widget _header() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      ListSearchField(cubit: _cubit, hint: 'Buscar por nome ou SKU'),
      BlocBuilder<
        ProductListCubit,
        PagedListState<ProductSummary, ProductFilters>
      >(
        bloc: _cubit,
        builder: (context, state) => Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            CfFilterButton(count: state.filters.activeCount, onTap: _filter),
            CfChip(
              label: productSorts[state.filters.sort]!,
              icon: AppIcons.sort,
              trailingIcon: AppIcons.chevronDown,
              onTap: _sort,
            ),
          ],
        ),
      ),
    ],
  );

  Widget _row(BuildContext context, ProductSummary item) {
    final price = formatMoney(item.salePrice);
    final margin = switch (estimate(item.salePrice, item.unitCost, item.fees)) {
      PricingOk(:final value) => value.netMargin,
      PricingFailed() => null,
    };
    final c = context.colors;
    return CfListRow(
      title: item.name,
      dimmed: !item.isActive,
      value: price,
      valueSemantics: 'preço $price',
      subtitle: item.sku,
      leading: ProductThumbnail(
        photos: widget.deps.photos,
        photoId: item.photoId,
      ),
      details: CfPairWrap(
        start: Text(
          'Custo ${formatMoney(item.unitCost)} · '
          'margem ${formatPercent(margin)}',
          style: AppText.support.copyWith(color: c.text),
        ),
        end: item.isActive
            ? const SizedBox.shrink()
            : Text(
                'Inativo',
                style: AppText.support.copyWith(color: c.textSecondary),
              ),
      ),
      onTap: () => context.push(ProductRoutes.product(item.id)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CfTabHeader(
            title: 'Produtos',
            actions: [
              IconButton(
                onPressed: () => context.push(ProductRoutes.create),
                tooltip: 'Novo produto',
                icon: const Icon(AppIcons.add),
              ),
            ],
          ),
          Expanded(
            child: PagedListView(
              cubit: _cubit,
              header: _header(),
              itemBuilder: _row,
              emptyTitle: 'Nenhum produto ainda',
              emptyMessage:
                  'Os produtos guardam o custo e o preço para consultar '
                  'diante do cliente.',
              createLabel: 'Novo produto',
              onCreate: () => context.push(ProductRoutes.create),
              emptyFilteredTitle: 'Nenhum produto com esses filtros',
              errorTitle: 'Não foi possível carregar os produtos',
            ),
          ),
        ],
      ),
    ),
  );
}
