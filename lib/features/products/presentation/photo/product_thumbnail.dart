import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';

/// O lugar da foto do produto. Sem imagem, o ícone neutro.
class ProductThumbnail extends StatelessWidget {
  const ProductThumbnail({this.large = false, super.key});

  /// No alto do detalhe.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = large ? AppSizes.photo : AppSizes.thumbnail;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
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
