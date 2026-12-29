import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/lists/filter_sheet.dart';
import '../../domain/category.dart';
import '../../domain/product.dart';

const productSorts = {
  ProductSort.newest: 'Mais recentes',
  ProductSort.name: 'Nome',
  ProductSort.costAsc: 'Menor custo',
  ProductSort.priceDesc: 'Maior preço',
};

const _uncategorized = 'Sem categoria';

ProductFilters withSort(ProductFilters base, ProductSort sort) =>
    ProductFilters(status: base.status, category: base.category, sort: sort);

/// Uma opção por grupo; tocar na escolhida a tira. [categories] nulo é a
/// leitura que falhou.
Future<ProductFilters?> showProductFilterSheet(
  BuildContext context, {
  required ProductFilters current,
  required List<Category>? categories,
  required VoidCallback onManage,
}) => showFilterSheet<ProductFilters>(
  context,
  current: current,
  // A ordem não é filtro: limpar não a muda.
  cleared: ProductFilters(sort: current.sort),
  applyLabel: 'Ver produtos',
  builder: (context, draft, update) {
    Widget group(String title, List<Widget> chips) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text(title, style: AppText.label),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: chips,
        ),
      ],
    );

    Widget status(ProductStatus value, String label) => CfChip(
      label: label,
      selected: draft.status == value,
      onTap: () => update(
        ProductFilters(
          status: draft.status == value ? null : value,
          category: draft.category,
          sort: draft.sort,
        ),
      ),
    );

    Widget category(String? id, String name) {
      final selected = draft.category != null && draft.category!.id == id;
      return CfChip(
        label: name,
        selected: selected,
        onTap: () => update(
          ProductFilters(
            status: draft.status,
            category: selected ? null : (id: id, name: name),
            sort: draft.sort,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        group('Situação', [
          status(ProductStatus.active, 'Ativo'),
          status(ProductStatus.inactive, 'Inativo'),
        ]),
        group('Categoria', [
          for (final item in categories ?? const <Category>[])
            category(item.id, item.name),
          category(null, _uncategorized),
        ]),
        Align(
          alignment: Alignment.centerLeft,
          child: CfButton(
            label: 'Gerenciar categorias',
            variant: CfButtonVariant.text,
            onPressed: () {
              Navigator.of(context).pop();
              onManage();
            },
          ),
        ),
        if (categories == null)
          Text(
            'Não foi possível carregar as categorias.',
            style: AppText.support,
          ),
      ],
    );
  },
);
