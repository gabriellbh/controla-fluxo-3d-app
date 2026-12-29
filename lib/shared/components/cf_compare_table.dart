import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_typography.dart';
import 'cf_button.dart';

/// Uma célula e o que o leitor de tela ouve dela: a linha, a coluna e o valor.
typedef CfCompareCell = ({Widget child, String semantics});

typedef CfCompareRow = ({String label, List<CfCompareCell> cells});

/// Tabela lado a lado. A rolagem para o lado é uma só; os nomes das linhas
/// ficam fixos à esquerda e o cabeçalho, no alto.
class CfCompareTable extends StatefulWidget {
  const CfCompareTable({
    required this.header,
    required this.rows,
    required this.lastLabel,
    super.key,
  });

  final List<CfCompareCell> header;
  final List<CfCompareRow> rows;

  /// Botão que leva à última coluna, quando ela não cabe.
  final String lastLabel;

  @override
  State<CfCompareTable> createState() => _CfCompareTableState();
}

class _CfCompareTableState extends State<CfCompareTable> {
  final _sideways = ScrollController();

  @override
  void dispose() {
    _sideways.dispose();
    super.dispose();
  }

  /// O nome é desenhado por cima, parado; a cópia invisível dá a altura.
  Widget _line(
    String label,
    List<CfCompareCell> cells, {
    required double labelWidth,
    required double columnWidth,
  }) {
    final c = context.colors;
    Widget boxed(Widget child) =>
        Padding(padding: const EdgeInsets.all(AppSpacing.sm), child: child);
    final name = Text(
      label,
      style: AppText.support.copyWith(color: c.textSecondary),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: labelWidth,
                child: Visibility.maintain(visible: false, child: boxed(name)),
              ),
              for (final cell in cells)
                SizedBox(
                  width: columnWidth,
                  child: Semantics(
                    label: cell.semantics,
                    container: true,
                    excludeSemantics: true,
                    child: boxed(cell.child),
                  ),
                ),
            ],
          ),
          AnimatedBuilder(
            animation: _sideways,
            builder: (context, child) => Positioned(
              left: _sideways.hasClients ? max(0, _sideways.offset) : 0,
              top: 0,
              bottom: 0,
              width: labelWidth,
              child: child!,
            ),
            // O leitor de tela ouve o nome da linha em cada célula.
            child: ExcludeSemantics(
              child: ColoredBox(color: c.background, child: boxed(name)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
      final labelWidth = min(
        AppSizes.compareLabel * scale,
        constraints.maxWidth * 0.4,
      );
      final columnWidth = min(
        AppSizes.compareColumn * scale,
        constraints.maxWidth - labelWidth,
      );
      final width = labelWidth + columnWidth * widget.header.length;
      Widget line(String label, List<CfCompareCell> cells) =>
          _line(label, cells, labelWidth: labelWidth, columnWidth: columnWidth);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (width > constraints.maxWidth)
            Align(
              alignment: Alignment.centerLeft,
              child: CfButton(
                label: widget.lastLabel,
                variant: CfButtonVariant.text,
                onPressed: () => _sideways.animateTo(
                  _sideways.position.maxScrollExtent,
                  duration: AppMotion.of(context, AppMotion.sheet),
                  curve: AppMotion.curve,
                ),
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              controller: _sideways,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    line('Item', widget.header),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final row in widget.rows)
                              line(row.label, row.cells),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
