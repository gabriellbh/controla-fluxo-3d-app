import 'package:flutter/material.dart';

import '../../../../shared/components/components.dart';
import '../../domain/product.dart';
import '../products_area.dart';
import 'originated_links.dart';

/// Uma simulação pode originar vários produtos; o formulário avisa. Sem
/// conseguir contar, não mostra nada.
class OriginWarning extends StatefulWidget {
  const OriginWarning({
    required this.deps,
    required this.simulationId,
    required this.onOpen,
    super.key,
  });

  final ProductsDeps deps;
  final String simulationId;
  final ValueChanged<String> onOpen;

  @override
  State<OriginWarning> createState() => _OriginWarningState();
}

class _OriginWarningState extends State<OriginWarning> {
  late final Future<List<OriginatedProduct>> _products = widget.deps.products
      .originatedFrom(widget.simulationId);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _products,
    builder: (context, snapshot) {
      final products = snapshot.data;
      if (products == null || products.isEmpty) return const SizedBox.shrink();
      final count = products.length == 1
          ? '1 produto'
          : '${products.length} produtos';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CfNote(
            kind: CfNoteKind.warning,
            message: 'Esta simulação já originou $count.',
          ),
          OriginatedLinks(products: products, onOpen: widget.onOpen),
        ],
      );
    },
  );
}
