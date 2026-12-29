import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../domain/compare_simulations.dart';
import '../../domain/parameter_update.dart';
import '../../domain/simulation.dart';
import '../form/simulation_form_cubit.dart';
import '../form/simulation_values.dart';
import 'change_row.dart';
import 'substitute_fields.dart';
import 'update_texts.dart';

/// Mostra o que muda antes de aplicar; devolve o plano confirmado, ou nada
/// (RF-M009-06). Uma releitura dos cadastros refaz os valores na tela.
Future<UpdatePlan?> openUpdatePage(
  BuildContext context,
  SimulationFormCubit cubit,
) => Navigator.of(context, rootNavigator: true).push<UpdatePlan>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => _UpdatePage(cubit: cubit),
  ),
);

class _UpdatePage extends StatefulWidget {
  const _UpdatePage({required this.cubit});

  final SimulationFormCubit cubit;

  @override
  State<_UpdatePage> createState() => _UpdatePageState();
}

class _UpdatePageState extends State<_UpdatePage> {
  Substitutes _chosen = noSubstitutes;

  Widget _title(String text) => Semantics(
    header: true,
    child: Text(
      text,
      style: AppText.section.copyWith(color: context.colors.text),
    ),
  );

  List<Widget> _effect(Calculation now, Calculation after) {
    final cost = after.cost;
    final quote = after.quote;
    if (cost == null || quote == null) {
      return [const Text('Corrija as pendências para ver o efeito.')];
    }
    Widget row(String label, Decimal? before, Decimal next) {
      final [_, cell] = compareValues([before, next]);
      final difference = cell.difference;
      return ChangeRow(
        label: label,
        before: formatMoney(before),
        after: formatMoney(next),
        difference: difference == null ? null : moneyDifference(difference),
      );
    }

    return [
      row('Custo por peça', now.cost?.unitCost, cost.unitCost),
      row('Preço mínimo', now.quote?.minimum, quote.minimum),
      row('Preço sugerido', now.quote?.suggested.price, quote.suggested.price),
      row(
        'Lucro por peça',
        now.quote?.suggested.profit,
        quote.suggested.profit,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<SimulationFormCubit, SimulationFormState>(
        bloc: widget.cubit,
        builder: (context, state) {
          final values = state.values;
          // Refeito a cada construção: o plano mostrado é o aplicado.
          final plan = planUpdate(
            readValues(values).draft,
            state.registry,
            values.saved!,
            _chosen,
          );
          final after = plan.after;
          final secondary = AppText.support.copyWith(
            color: context.colors.textSecondary,
          );
          return Scaffold(
            appBar: AppBar(
              leading: const CloseButton(),
              title: const AppMaxTextScale(
                max: AppTextScale.header,
                child: Text('Atualizar parâmetros'),
              ),
            ),
            body: ListView(
              padding: AppSpacing.screen,
              children: [
                SubstituteFields(
                  unavailable: plan.unavailable,
                  registry: state.registry,
                  lineTypes: [
                    for (final line in values.materials) line.materialTypeId,
                  ],
                  chosen: _chosen,
                  onChanged: (chosen) => setState(() => _chosen = chosen),
                ),
                if (plan.changes.isNotEmpty) ...[
                  _title('O que mudou nos cadastros'),
                  for (final change in plan.changes)
                    ChangeRow(
                      label: changeLabel(values, change),
                      before: valueText(change.parameter, change.before),
                      after: valueText(change.parameter, change.after),
                    ),
                  const SizedBox(height: AppSpacing.xl),
                ],
                if (plan.kept.isNotEmpty) ...[
                  Text(
                    'Sem valor atual. O valor salvo será mantido: '
                    '${plan.kept.map(parameterLabel).join(', ')}.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (after == null)
                  const Text('Escolha um substituto para continuar.')
                else ...[
                  _title('Efeito nesta simulação'),
                  ..._effect(state.calculation, after),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Peso, tempo e valores que você ajustou à mão continuam '
                  'iguais. Nada é gravado até você salvar a simulação.',
                  style: secondary,
                ),
              ],
            ),
            bottomNavigationBar: CfFooterActions(
              children: [
                CfButton(
                  label: 'Cancelar',
                  variant: CfButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                CfButton(
                  label: 'Aplicar',
                  onPressed: after == null
                      ? null
                      : () => Navigator.of(context).pop(plan),
                ),
              ],
            ),
          );
        },
      );
}
