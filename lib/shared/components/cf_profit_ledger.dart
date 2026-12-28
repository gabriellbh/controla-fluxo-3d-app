import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import 'cf_list_row.dart';

enum CfLedgerKind { total, deduction, profit, loss, voided }

/// Uma linha da conta. [start] e [end] são a posição da barra, de 0 a 1 sobre o
/// bruto; o valor já chega formatado, com o sinal.
@immutable
class CfLedgerEntry {
  const CfLedgerEntry({
    required this.label,
    required this.value,
    required this.kind,
    required this.start,
    required this.end,
    this.note,
  });

  final String label;
  final String value;
  final CfLedgerKind kind;
  final double start;
  final double end;

  /// `14%` ou `1 pedido × R$ 4,00`.
  final String? note;
}

/// A conta do bruto ao lucro. Cada barra começa onde a anterior terminou.
class CfProfitLedger extends StatelessWidget {
  const CfProfitLedger({required this.entries, super.key});

  final List<CfLedgerEntry> entries;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [for (final entry in entries) _LedgerRow(entry)],
  );
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow(this.entry);

  final CfLedgerEntry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final emphasized = entry.kind != CfLedgerKind.deduction;
    final base = emphasized ? AppText.bodyStrong : AppText.body;
    final barColor = switch (entry.kind) {
      CfLedgerKind.total => c.text,
      CfLedgerKind.deduction => c.borderField,
      CfLedgerKind.profit => c.profit,
      CfLedgerKind.loss => c.loss,
      CfLedgerKind.voided => c.textSecondary,
    };
    final valueColor = switch (entry.kind) {
      CfLedgerKind.total || CfLedgerKind.deduction => c.text,
      _ => barColor,
    };

    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.fromLTRB(0, 7, 0, 8),
        decoration: emphasized
            ? BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              )
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 5,
          children: [
            CfPairWrap(
              start: Text.rich(
                TextSpan(
                  text: entry.label,
                  children: [
                    if (entry.note != null)
                      TextSpan(
                        text: ' ${entry.note}',
                        style: AppText.support.copyWith(color: c.textSecondary),
                      ),
                  ],
                ),
                style: base.copyWith(
                  color: emphasized ? c.text : c.textSecondary,
                ),
              ),
              end: Text(entry.value, style: base.copyWith(color: valueColor)),
            ),
            ExcludeSemantics(
              child: SizedBox(
                height: 4,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final start = entry.start.clamp(0, 1).toDouble();
                    final end = entry.end.clamp(start, 1).toDouble();
                    final barWidth = ((end - start) * width)
                        .clamp(2, width)
                        .toDouble();
                    final left = (start * width)
                        .clamp(0, width - barWidth)
                        .toDouble();
                    return Stack(
                      children: [
                        Positioned(
                          left: left,
                          width: barWidth,
                          top: 0,
                          bottom: 0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: barColor,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
