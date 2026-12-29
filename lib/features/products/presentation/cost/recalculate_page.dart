import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/forms/form_loader.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../../../shared/forms/record_form_scaffold.dart';
import '../../../pricing/domain/pricing.dart';
import '../../../pricing/domain/rules_version.dart';
import '../../../simulations/domain/load_sources.dart';
import '../../../simulations/domain/parameter_update.dart';
import '../../../simulations/domain/simulation.dart';
import '../../../simulations/presentation/form/simulation_form_cubit.dart';
import '../../../simulations/presentation/form/simulation_values.dart';
import '../../../simulations/presentation/issue_texts.dart';
import '../../../simulations/presentation/update/change_row.dart';
import '../../../simulations/presentation/update/substitute_fields.dart';
import '../../../simulations/presentation/update/update_texts.dart';
import '../../../simulations/presentation/update_required.dart';
import '../../domain/estimate.dart';
import '../../domain/product.dart';
import '../../domain/product_from.dart';
import '../../domain/recalculate.dart';
import '../products_area.dart';

typedef _Opened = ({Product product, SimulationSources sources});

/// Mostra o que muda antes de aplicar; o plano mostrado é o gravado
/// (RF-M010-06).
class RecalculatePage extends StatelessWidget {
  const RecalculatePage({required this.deps, required this.id, super.key});

  final ProductsDeps deps;
  final String id;

  Future<_Opened> _load() async {
    // Em sequência: uma falha chega com o próprio código.
    final product = await deps.products.find(id);
    final sources = await LoadSources(
      printers: deps.printers,
      types: deps.types,
      rolls: deps.rolls,
      channels: deps.channels,
      settings: deps.settings,
    )();
    return (product: product, sources: sources);
  }

  @override
  Widget build(BuildContext context) => FormLoader<_Opened>(
    load: _load,
    errorTitle: 'Não foi possível abrir o recálculo',
    missingTitle: 'Este produto não existe mais',
    backLabel: 'Ver os produtos',
    onBack: () => context.go(ProductRoutes.list),
    builder: (context, opened) {
      final product = opened.product;
      final rules = product.costing?.rulesVersion;
      if (rules != null && !canRecalculate(rules)) {
        return newerRules(context, product.name, 'recalcular');
      }
      // Sem dados técnicos não há o que recalcular.
      if (product.technical == null) {
        return Scaffold(
          appBar: AppBar(leading: const CloseButton()),
          body: const CfEmptyState(
            icon: AppIcons.info,
            title: 'Este produto não tem dados técnicos',
            message: 'Informe o custo ou inclua os dados na edição.',
          ),
        );
      }
      return _Recalculate(deps: deps, opened: opened, load: _load);
    },
  );
}

/// Conferido no destino: vale também para o endereço (RN-M010-07).
Widget newerRules(BuildContext context, String name, String purpose) =>
    UpdateRequired(
      name: name,
      purpose: purpose,
      message:
          'Este produto foi salvo com regras de cálculo mais novas. Você '
          'ainda pode consultá-lo.',
      viewLabel: 'Ver o produto',
      onView: () => context.pop(),
    );

class _Recalculate extends StatefulWidget {
  const _Recalculate({
    required this.deps,
    required this.opened,
    required this.load,
  });

  final ProductsDeps deps;
  final _Opened opened;
  final Future<_Opened> Function() load;

  @override
  State<_Recalculate> createState() => _RecalculateState();
}

class _RecalculateState extends State<_Recalculate> {
  late _Opened _opened = widget.opened;
  Substitutes _chosen = noSubstitutes;

  /// Se o preço padrão passa a ser o novo sugerido.
  late final _cubit = RecordFormCubit<bool>(
    initial: false,
    target: widget.opened.product.info.target,
    save: (applyPrice, target) {
      final plan = _plan();
      return widget.deps.products.recalculate(
        target!,
        plan.costing!,
        applyPrice ? plan.after!.suggestedPrice : null,
      );
    },
    reload: _reload,
  );

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  RecalculationPlan _plan() =>
      planRecalculation(_opened.product, _opened.sources, _chosen);

  Future<(bool, RecordTarget)> _reload() async {
    _opened = await widget.load();
    _chosen = noSubstitutes;
    return (false, _opened.product.info.target);
  }

  /// Abre um cadastro por cima e refaz a conta ao voltar.
  Future<void> _open(String path) async {
    await context.push<void>(path);
    if (!mounted) return;
    try {
      final opened = await widget.load();
      if (mounted) setState(() => _opened = opened);
    } on AppError {
      // A conta na tela continua.
    }
  }

  Widget _title(String text) => Semantics(
    header: true,
    child: Text(
      text,
      style: AppText.section.copyWith(color: context.colors.text),
    ),
  );

  String _changeLabel(ParameterChange change) {
    final index = change.line;
    if (index == null) return parameterLabel(change.parameter);
    final line = _opened.product.technical!.materials[index];
    final roll = line.rollLabel;
    return roll == null ? 'Custo padrão de ${line.materialName}' : 'Rolo $roll';
  }

  Widget _money(String label, Decimal? before, Decimal? after) {
    final difference = before == null || after == null
        ? null
        : subtractDecimals(after, before);
    return ChangeRow(
      label: label,
      before: formatMoney(before),
      after: formatMoney(after),
      difference: difference == null ? null : moneyDifference(difference),
    );
  }

  Decimal? _profit(Decimal unitCost, ProductFees fees) =>
      switch (estimate(_opened.product.salePrice, unitCost, fees)) {
        PricingOk(:final value) => value.profit,
        PricingFailed() => null,
      };

  List<Widget> _effect(RecalculationPlan plan) {
    final product = _opened.product;
    final after = plan.after!;
    final before = plan.before;
    final fees = feesFromCosting(plan.costing!);
    final price = formatMoney(product.salePrice);
    return [
      _title('Custo e resultado no preço atual'),
      _money('Custo por peça', before.unitCost, after.unitCost),
      _money(
        'Preço mínimo',
        minimumPrice(before.unitCost, product.fees),
        minimumPrice(after.unitCost, fees),
      ),
      _money('Preço sugerido', before.suggestedPrice, after.suggestedPrice),
      _money(
        'Lucro a $price',
        _profit(before.unitCost, product.fees),
        _profit(after.unitCost, fees),
      ),
      ChangeRow(
        label: 'Margem a $price',
        before: formatPercent(before.netMargin),
        after: formatPercent(after.netMargin),
      ),
      CfKeyValue(
        label: 'Margem no preço sugerido',
        value: formatPercent(after.netMarginAtSuggested),
      ),
    ];
  }

  bool _equal(Decimal? a, Decimal b) => a != null && compareDecimals(a, b) == 0;

  bool _sameCost(RecalculationPlan plan) =>
      plan.after != null && _equal(plan.before.unitCost, plan.after!.unitCost);

  bool _unchanged(RecalculationPlan plan) =>
      _sameCost(plan) &&
      _equal(plan.before.suggestedPrice, plan.after!.suggestedPrice);

  /// O que falta para calcular, com os textos e atalhos da simulação.
  List<Widget> _pending(RecalculationPlan plan) {
    final pending = plan.pending;
    if (pending == null) return const [];
    final values = SimulationValues.from(pending.draft);
    final issues = listIssues(
      SimulationFormState(
        form: RecordFormState(initial: values, values: values),
        registry: _opened.sources,
        sources: _opened.sources,
        calculation: pending.calculation,
        fieldErrors: const {},
      ),
    );
    return [
      for (final issue in issues)
        CfNote(
          kind: CfNoteKind.warning,
          message: issue.text,
          actionLabel: issue.shortcut?.label,
          onAction: issue.shortcut == null
              ? null
              : () => _open(issue.shortcut!.path),
        ),
    ];
  }

  List<Widget> _fields(BuildContext context, RecordFormState<bool> state) {
    final plan = _plan();
    final product = _opened.product;
    final missing = plan.unavailable;
    final substituting =
        missing.printer || missing.channel || missing.lines.isNotEmpty;
    final after = plan.after;
    final c = context.colors;
    final secondary = AppText.support.copyWith(color: c.textSecondary);

    return [
      Text(product.name, style: AppText.bodyStrong.copyWith(color: c.text)),
      if (substituting)
        SubstituteFields(
          unavailable: missing,
          registry: _opened.sources,
          lineTypes: [
            for (final line in product.technical!.materials)
              line.materialTypeId,
          ],
          chosen: _chosen,
          onChanged: (chosen) => setState(() => _chosen = chosen),
        ),
      if (plan.changes.isNotEmpty) ...[
        _title('O que mudou nos cadastros'),
        for (final change in plan.changes)
          ChangeRow(
            label: _changeLabel(change),
            before: valueText(change.parameter, change.before),
            after: valueText(change.parameter, change.after),
          ),
      ],
      if (plan.kept.isNotEmpty)
        Text(
          'Sem valor atual. O valor salvo será mantido: '
          '${plan.kept.map(parameterLabel).join(', ')}.',
        ),
      if (substituting && after == null)
        const Text('Escolha um substituto para continuar.')
      else
        ..._pending(plan),
      if (after != null) ..._effect(plan),
      if (_sameCost(plan))
        const CfNote(
          kind: CfNoteKind.info,
          message: 'O custo já está atualizado.',
        ),
      if (after != null)
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: c.border),
            borderRadius: AppRadius.medium,
          ),
          child: CheckboxListTile(
            value: state.values,
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: (value) => _cubit.change(value ?? false),
            title: Text(
              'Mudar o preço para ${formatMoney(after.suggestedPrice)}',
              style: AppText.bodyStrong.copyWith(color: c.text),
            ),
            subtitle: Text(
              'Novo preço sugerido. Desmarcado, o preço continua '
              '${formatMoney(product.salePrice)}.',
              style: secondary,
            ),
          ),
        ),
      Text('Vendas já registradas não mudam.', style: secondary),
    ];
  }

  @override
  Widget build(BuildContext context) => RecordFormScaffold<bool>(
    cubit: _cubit,
    forms: widget.deps.forms,
    texts: const (
      title: 'Recalcular custo',
      submit: 'Aplicar custo',
      saved: 'Custo recalculado.',
      failed: 'O custo não foi recalculado.',
      unknown: 'Não sabemos se o custo foi recalculado',
    ),
    onReload: (_) => setState(() {}),
    onSaved: (context, id) => context.pop(),
    onDeleted: (context) => context.go(ProductRoutes.list),
    onViewList: (context) => context.go(ProductRoutes.list),
    fields: _fields,
    actions: (context, state) {
      final plan = _plan();
      return [
        CfButton(
          label: 'Cancelar',
          variant: CfButtonVariant.secondary,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        CfButton(
          label: 'Aplicar custo',
          loading: state.outcome == FormOutcome.saving,
          onPressed: plan.after == null || _unchanged(plan)
              ? null
              : _cubit.submit,
        ),
      ];
    },
  );
}
