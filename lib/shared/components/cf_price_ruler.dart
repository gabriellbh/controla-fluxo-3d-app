import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_typography.dart';

/// Régua do custo ao preço. Cinza até o mínimo, onde há prejuízo; azul dali ao
/// preço, que é o espaço para desconto.
///
/// As frações são só posição na tela, de 0 a 1. Quem chama as obtém com o módulo
/// decimal; os valores exibidos já chegam formatados.
class CfPriceRuler extends StatelessWidget {
  const CfPriceRuler({
    required this.cost,
    required this.minimum,
    required this.price,
    required this.costFraction,
    required this.minimumFraction,
    this.priceLabel = 'Preço',
    this.testedFraction,
    super.key,
  });

  final String cost;
  final String minimum;
  final String price;
  final double costFraction;
  final double minimumFraction;
  final String priceLabel;

  /// Preço em teste. Abaixo do mínimo, aparece em vermelho.
  final double? testedFraction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final items = [('Custo', cost), ('Mínimo', minimum), (priceLabel, price)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        ExcludeSemantics(
          child: CustomPaint(
            size: const Size(double.infinity, 32),
            painter: _RulerPainter(
              colors: c,
              cost: costFraction.clamp(0, 1).toDouble(),
              minimum: minimumFraction.clamp(0, 1).toDouble(),
              tested: testedFraction?.clamp(0, 1).toDouble(),
            ),
          ),
        ),
        if (isLargeText(context))
          for (final (label, value) in items)
            _value(c, label, value, CrossAxisAlignment.start)
        else
          Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _value(
                    c,
                    items[i].$1,
                    items[i].$2,
                    const [
                      CrossAxisAlignment.start,
                      CrossAxisAlignment.center,
                      CrossAxisAlignment.end,
                    ][i],
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _value(
    AppColors c,
    String label,
    String value,
    CrossAxisAlignment alignment,
  ) => MergeSemantics(
    child: Column(
      crossAxisAlignment: alignment,
      children: [
        Text(label, style: AppText.support.copyWith(color: c.textSecondary)),
        Text(value, style: AppText.bodyStrong.copyWith(color: c.text)),
      ],
    ),
  );
}

class _RulerPainter extends CustomPainter {
  const _RulerPainter({
    required this.colors,
    required this.cost,
    required this.minimum,
    required this.tested,
  });

  final AppColors colors;
  final double cost;
  final double minimum;
  final double? tested;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final track = RRect.fromLTRBR(
      0,
      middle - 5,
      size.width,
      middle + 5,
      const Radius.circular(5),
    );
    canvas
      ..save()
      ..clipRRect(track)
      ..drawRect(
        Rect.fromLTRB(0, 0, size.width * minimum, size.height),
        Paint()..color = colors.border,
      )
      ..drawRect(
        Rect.fromLTRB(size.width * minimum, 0, size.width, size.height),
        Paint()..color = colors.highlight,
      )
      ..restore();

    void tick(double at, double height, Color color) => canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width * at, middle),
          width: 3,
          height: height,
        ),
        const Radius.circular(2),
      ),
      Paint()..color = color,
    );
    tick(cost, 26, colors.borderField);
    tick(minimum, 32, colors.text);

    final mark = tested;
    if (mark != null) {
      final center = Offset(size.width * mark, middle);
      canvas
        ..drawCircle(
          center,
          9,
          Paint()..color = mark < minimum ? colors.loss : colors.highlight,
        )
        ..drawCircle(center, 5, Paint()..color = colors.background);
    }
  }

  @override
  bool shouldRepaint(_RulerPainter old) =>
      old.cost != cost || old.minimum != minimum || old.tested != tested;
}
