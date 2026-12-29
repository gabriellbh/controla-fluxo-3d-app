import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';

/// O lugar da foto na lista. Sem imagem, o ícone neutro.
class ProductThumbnail extends StatelessWidget {
  const ProductThumbnail({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        width: AppSizes.thumbnail,
        height: AppSizes.thumbnail,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: AppRadius.medium,
          border: Border.all(color: c.border),
        ),
        child: Icon(
          AppIcons.noPhoto,
          size: AppSizes.icon,
          color: c.textSecondary,
        ),
      ),
    );
  }
}
