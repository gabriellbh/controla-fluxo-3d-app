/// O resumo aberto e a lista do que falta.
library;

import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/format/formats.dart';
import '../../../pricing/domain/pricing.dart';
import '../issue_texts.dart';
import '../result/result_blocks.dart';
import 'adjustable_field.dart';
import 'form_view.dart';
import 'simulation_form_cubit.dart';

/// Devolve a pendência tocada, e se o toque foi no atalho.
typedef PickedIssue = ({FormIssue issue, bool shortcut});

String missingTitle(int count) =>
    count == 1 ? 'Falta 1 dado' : 'Faltam $count dados';

Future<PickedIssue?> showIssuesSheet(
  BuildContext context,
  List<FormIssue> issues,
) => showCfSheet<PickedIssue>(
  context,
  title: missingTitle(issues.length),
  builder: (context) {
    final c = context.colors;
    void pick(FormIssue issue, {required bool shortcut}) =>
        Navigator.of(context).pop((issue: issue, shortcut: shortcut));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'O preço aparece assim que estes dados forem informados. O que você '
          'digitou continua aqui.',
          style: AppText.body.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final issue in issues)
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border)),
            ),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                Icon(
                  AppIcons.error,
                  size: AppSizes.iconSmall,
                  color: c.warning,
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => pick(issue, shortcut: issue.field == null),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSizes.control,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.sm,
                          ),
                          child: Text(
                            issue.text,
                            style: AppText.bodyStrong.copyWith(color: c.text),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (issue.shortcut case final shortcut?)
                  Flexible(
                    child: CfButton(
                      label: shortcut.label,
                      variant: CfButtonVariant.text,
                      onPressed: () => pick(issue, shortcut: true),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  },
);

/// O que a pessoa pediu a partir do resultado.
enum ResultAction { testPrice, compare }

/// Resultado completo, com o modo de preço editável (RF-M008-08).
Future<ResultAction?> showResultSheet(
  BuildContext context, {
  required SimulationFormCubit cubit,
  required FormView Function(SimulationFormState state) view,
}) => showCfSheet<ResultAction>(
  context,
  title: 'Resultado',
  builder: (context) => BlocBuilder<SimulationFormCubit, SimulationFormState>(
    bloc: cubit,
    builder: (context, state) => _Result(view: view(state)),
  ),
);

class _Result extends StatelessWidget {
  const _Result({required this.view});

  final FormView view;

  @override
  Widget build(BuildContext context) {
    final values = view.values;
    final calculation = view.state.calculation;
    final cost = calculation.cost;
    final quote = calculation.quote;
    final pieces = calculation.batch.pieces ?? 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        if (quote != null) ResultHeadline(price: quote.suggested.price),
        CfSegmented<PriceMode>(
          options: const {
            PriceMode.margin: 'Margem',
            PriceMode.markup: 'Markup',
          },
          value: values.priceMode,
          onChanged: (mode) =>
              view.cubit.change(view.values.copyWith(priceMode: mode)),
        ),
        if (values.priceMode == PriceMode.margin)
          AdjustableField(
            view: view,
            field: 'margin',
            label: 'Margem desejada',
            unit: '%',
            adjustment: values.margin,
            suggestion: calculation.suggestions.margin,
            format: formatPercent,
            origin: 'Do canal ${calculation.channel?.name}',
            apply: (value) => view.values.copyWith(margin: value),
          )
        else
          DecimalField.percent(
            label: 'Markup',
            controller: view.number('markup'),
            focusNode: view.focusOf('markup'),
            error: view.errorFor('markup'),
            onChanged: (text) =>
                view.typed('markup', text, view.values.copyWith(markup: text)),
          ),
        if (quote != null && cost != null) ...[
          ResultRuler(unitCost: cost.unitCost, quote: quote),
          DiscountRoom(quote: quote),
          ResultAmounts(quote: quote, pieces: pieces),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final (label, action) in const [
                ('Testar um preço', ResultAction.testPrice),
                ('Comparar canais', ResultAction.compare),
              ])
                CfButton(
                  label: label,
                  variant: CfButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).pop(action),
                ),
            ],
          ),
        ],
        if (cost != null) ...[
          CfKeyValue(
            label: 'Custo por peça',
            value: formatMoney(cost.unitCost),
          ),
          CostComposition(cost: cost),
        ],
      ],
    );
  }
}
