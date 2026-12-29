import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../domain/product.dart';
import '../../domain/product_repository.dart';

const _reasons = {
  CostReason.manual: 'Custo informado',
  CostReason.recalculation: 'Recálculo',
};

/// Mudanças do custo, das mais recentes, 20 por vez. Com [key] pela versão do
/// produto, relê quando ele muda.
class CostHistory extends StatefulWidget {
  const CostHistory({
    required this.products,
    required this.productId,
    super.key,
  });

  final ProductRepository products;
  final String productId;

  @override
  State<CostHistory> createState() => _CostHistoryState();
}

class _CostHistoryState extends State<CostHistory> {
  final _items = <CostChange>[];
  int _total = 0;
  int _page = 0;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _more();
  }

  Future<void> _more() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final page = await widget.products.costHistory(
        widget.productId,
        _page + 1,
      );
      if (!mounted) return;
      _page++;
      _total = page.total;
      _items.addAll(page.items);
    } on AppError {
      if (!mounted) return;
      _failed = true;
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final secondary = AppText.support.copyWith(
      color: context.colors.textSecondary,
    );
    if (_failed && _items.isEmpty) {
      return CfNote(
        kind: CfNoteKind.error,
        message: 'Não foi possível carregar o histórico.',
        actionLabel: 'Tentar novamente',
        onAction: _more,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final change in _items)
          CfKeyValue(
            label: [
              formatDate(change.changedAt),
              _reasons[change.reason],
              change.changedBy ?? 'Sistema',
            ].join(' · '),
            value:
                '${formatMoney(change.previousCost)} → '
                '${formatMoney(change.newCost)}',
          ),
        if (_loading)
          Semantics(label: 'Carregando', child: const CfSkeleton())
        else if (_items.isEmpty)
          Text('O custo ainda não mudou.', style: secondary)
        else if (_items.length < _total)
          CfButton(
            label: 'Ver mais',
            variant: CfButtonVariant.text,
            onPressed: _more,
          ),
      ],
    );
  }
}
