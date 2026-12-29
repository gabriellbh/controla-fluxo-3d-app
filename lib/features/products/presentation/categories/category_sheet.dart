import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../shared/components/components.dart';
import '../../domain/category.dart';

/// O que foi pedido na folha de categoria.
sealed class CategoryPick {
  const CategoryPick();
}

/// `category` nula é "Sem categoria".
final class PickedCategory extends CategoryPick {
  const PickedCategory(this.category);

  final Category? category;
}

final class CreateCategory extends CategoryPick {
  const CreateCategory();
}

final class ManageCategories extends CategoryPick {
  const ManageCategories();
}

Future<CategoryPick?> showCategorySheet(
  BuildContext context, {
  required List<Category> categories,
  required String? selected,
}) => showCfSheet<CategoryPick>(
  context,
  title: 'Categoria',
  builder: (context) {
    Widget option(Category? category) => CfListRow(
      title: category?.name ?? 'Sem categoria',
      status: category?.id == selected
          ? const CfStatus(CfStatusKind.ready, label: 'Escolhida')
          : null,
      onTap: () => Navigator.of(context).pop(PickedCategory(category)),
    );

    Widget action(String label, IconData icon, CategoryPick pick) => Align(
      alignment: Alignment.centerLeft,
      child: CfButton(
        label: label,
        icon: icon,
        variant: CfButtonVariant.text,
        onPressed: () => Navigator.of(context).pop(pick),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        option(null),
        for (final category in categories) option(category),
        const SizedBox(height: AppSpacing.sm),
        action('Nova categoria', AppIcons.add, const CreateCategory()),
        action(
          'Gerenciar categorias',
          AppIcons.settings,
          const ManageCategories(),
        ),
      ],
    );
  },
);
