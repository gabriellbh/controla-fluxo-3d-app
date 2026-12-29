import 'package:flutter/material.dart';

import '../../../../shared/components/components.dart';
import '../../domain/product.dart';

class OriginatedLinks extends StatelessWidget {
  const OriginatedLinks({
    required this.products,
    required this.onOpen,
    super.key,
  });

  final List<OriginatedProduct> products;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final product in products)
        CfButton(
          label: product.isActive ? product.name : '${product.name} (inativo)',
          variant: CfButtonVariant.text,
          onPressed: () => onOpen(product.id),
        ),
    ],
  );
}
