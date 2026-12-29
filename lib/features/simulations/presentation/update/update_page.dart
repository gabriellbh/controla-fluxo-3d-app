import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../materials/domain/roll_rules.dart';
import '../../domain/compare_simulations.dart';
import '../../domain/parameter_update.dart';
import '../../domain/simulation.dart';
import '../form/pick_sheet.dart';
import '../form/simulation_form_cubit.dart';
import '../form/simulation_values.dart';
import 'update_texts.dart';

/// O custo padrão, que não é um rolo.
const _defaultCost = '';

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

  Widget _change(
    String label,
    String before,
    String after, [
    String? difference,
  ]) {
    final c = context.colors;
    final secondary = AppText.support.copyWith(color: c.textSecondary);
    return MergeSemantics(
      child: Semantics(
        label: [
          '$label: de $before para $after',
          if (difference != null) 'diferença $difference',
        ].join(', '),
        excludeSemantics: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: c.border)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs,
              children: [
                Text(label, style: secondary),
                CfPairWrap(
                  start: Wrap(
                    spacing: AppSpacing.md,
                    children: [
                      Text(
                        before,
                        style: AppText.body.copyWith(color: c.textSecondary),
                      ),
                      Text(
                        '→',
                        style: AppText.body.copyWith(color: c.textSecondary),
                      ),
                      Text(
                        after,
                        style: AppText.section.copyWith(color: c.text),
                      ),
                    ],
                  ),
                  end: Text(difference ?? '', style: secondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _substitute({
    required String label,
    required String? selected,
    required List<PickOption> options,
    required ValueChanged<String> onChosen,
  }) => CfSelectField(
    label: label,
    value: options.where((option) => option.id == selected).firstOrNull?.title,
    onTap: () async {
      final id = await showPickSheet(
        context,
        title: label,
        selected: selected,
        options: options,
      );
      if (id != null && mounted) onChosen(id);
    },
  );

  List<Widget> _substitutes(SimulationFormState state, Unavailable missing) {
    final registry = state.registry;
    final values = state.values;
    return [
      if (missing.printer)
        _substitute(
          label: 'Impressora no lugar da arquivada',
          selected: _chosen.printerId,
          options: [
            for (final item in registry.printers)
              (id: item.id, title: item.name, subtitle: null),
          ],
          onChosen: (id) => setState(
            () => _chosen = (
              printerId: id,
              channelId: _chosen.channelId,
              rolls: _chosen.rolls,
            ),
          ),
        ),
      for (final index in missing.lines)
        _substitute(
          label: 'Rolo no lugar do arquivado, material ${index + 1}',
          selected: _chosen.rolls.containsKey(index)
              ? _chosen.rolls[index] ?? _defaultCost
              : null,
          options: [
            for (final roll in registry.rolls)
              if (roll.materialTypeId == values.materials[index].materialTypeId)
                (
                  id: roll.id,
                  title: [
                    rollTitle(
                      materialName: roll.materialName,
                      color: roll.color,
                    ),
                    ?roll.brand,
                  ].join(' · '),
                  subtitle: null,
                ),
            (id: _defaultCost, title: 'Custo padrão', subtitle: null),
          ],
          onChosen: (id) => setState(
            () => _chosen = (
              printerId: _chosen.printerId,
              channelId: _chosen.channelId,
              rolls: {..._chosen.rolls, index: id == _defaultCost ? null : id},
            ),
          ),
        ),
      if (missing.channel)
        _substitute(
          label: 'Canal no lugar do arquivado',
          selected: _chosen.channelId,
          options: [
            for (final item in registry.channels)
              (id: item.id, title: item.name, subtitle: null),
          ],
          onChosen: (id) => setState(
            () => _chosen = (
              printerId: _chosen.printerId,
              channelId: id,
              rolls: _chosen.rolls,
            ),
          ),
        ),
    ];
  }

  List<Widget> _effect(Calculation now, Calculation after) {
    final cost = after.cost;
    final quote = after.quote;
    if (cost == null || quote == null) {
      return [const Text('Corrija as pendências para ver o efeito.')];
    }
    Widget row(String label, Decimal? before, Decimal next) {
      final [_, cell] = compareValues([before, next]);
      final difference = cell.difference;
      return _change(
        label,
        formatMoney(before),
        formatMoney(next),
        difference == null ? null : moneyDifference(difference),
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
                for (final field in _substitutes(state, plan.unavailable))
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: field,
                  ),
                if (plan.changes.isNotEmpty) ...[
                  _title('O que mudou nos cadastros'),
                  for (final change in plan.changes)
                    _change(
                      changeLabel(values, change),
                      valueText(change.parameter, change.before),
                      valueText(change.parameter, change.after),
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
