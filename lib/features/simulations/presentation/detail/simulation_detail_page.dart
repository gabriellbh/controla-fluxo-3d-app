import 'dart:async';

import 'package:flutter/material.dart' hide Simulation;
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/records.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/forms/record_detail_scaffold.dart';
import '../../../pricing/domain/pricing.dart';
import '../../../pricing/domain/rules_version.dart';
import '../../domain/compare_channels.dart';
import '../../domain/load_sources.dart';
import '../../domain/saved_values.dart';
import '../../domain/simulation.dart';
import '../channels/compare_channels_page.dart';
import '../form/simulation_values.dart';
import '../list/comparison_selection.dart';
import '../price_test/price_test_page.dart';
import '../result/result_blocks.dart';
import '../simulation_status.dart';
import '../simulations_area.dart';
import '../update/update_texts.dart';
import '../update_required.dart';
import 'simulation_data.dart';
import 'simulation_detail_cubit.dart';

enum _Action { review, update, create, duplicate, compare, remove }

class SimulationDetailPage extends StatefulWidget {
  const SimulationDetailPage({
    required this.deps,
    required this.id,
    required this.selection,
    this.slots,
    super.key,
  });

  final SimulationsDeps deps;
  final ComparisonSelection selection;
  final String id;
  final SimulationSlots? slots;

  @override
  State<SimulationDetailPage> createState() => _SimulationDetailPageState();
}

class _SimulationDetailPageState extends State<SimulationDetailPage> {
  late final _cubit = SimulationDetailCubit(
    id: widget.id,
    simulations: widget.deps.simulations,
    changes: widget.deps.changes,
  )..refresh();

  late final _load = LoadSources(
    printers: widget.deps.printers,
    types: widget.deps.types,
    rolls: widget.deps.rolls,
    channels: widget.deps.channels,
    settings: widget.deps.settings,
  );

  /// Só para o aviso: sem eles, o detalhe abre sem ele (RN-M009-03).
  SimulationSources? _sources;
  final _registry = <StreamSubscription<RecordChange>>[];
  int _read = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_readSources());
    for (final entity in const [
      'printer',
      'materialType',
      'roll',
      'channel',
      'settings',
    ]) {
      _registry.add(
        widget.deps.changes.of(entity).listen((_) => unawaited(_readSources())),
      );
    }
  }

  Future<void> _readSources() async {
    final request = ++_read;
    SimulationSources? sources;
    try {
      sources = await _load();
    } on Object {
      sources = null;
    }
    if (mounted && request == _read) setState(() => _sources = sources);
  }

  /// O que há para atualizar; nulo sem nada, ou sem como calcular.
  List<String>? _pending(Simulation simulation) {
    final sources = _sources;
    if (sources == null ||
        !canRecalculate(simulation.snapshot.costing.rulesVersion)) {
      return null;
    }
    final values = SimulationValues.fromSaved(simulation);
    final plan = pendingPlan(values, sources)!;
    final texts = [
      if (plan.changes.isNotEmpty)
        'Os cadastros mudaram depois desta simulação. Os valores salvos '
            'continuam iguais.',
      ...archivedTexts(values, plan),
    ];
    return texts.isEmpty ? null : texts;
  }

  /// A linha do canal salvo é o resultado salvo; as outras usam os valores
  /// salvos (RN-009-12). Escolher outro abre a edição, sem gravar.
  Future<void> _compare(Simulation simulation) async {
    final costing = simulation.snapshot.costing;
    final name = simulation.snapshot.details.name;
    if (!canRecalculate(costing.rulesVersion)) {
      await Navigator.of(context, rootNavigator: true).push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (context) => UpdateRequired(
            name: name,
            purpose: 'comparar canais',
            onView: () => Navigator.of(context).pop(),
          ),
        ),
      );
      return;
    }
    if (_sources == null) await _readSources();
    if (!mounted) return;
    final sources = _sources;
    if (sources == null) {
      return _toast('Não foi possível carregar os canais.');
    }
    final values = SimulationValues.fromSaved(simulation);
    final draft = readValues(values).draft;
    final compared = compareChannels(
      draft,
      withSaved(draft, sources, values.saved!),
      values.saved,
    );
    final id = await openChannelComparison(
      context,
      name: name,
      comparisons: (
        rows: [
          for (final row in compared.rows)
            row.isSelected
                ? (
                    channel: row.channel,
                    isSelected: true,
                    unitCost: costing.cost.unitCost,
                    quote: costing.quote,
                  )
                : row,
        ],
        unconfigured: compared.unconfigured,
      ),
    );
    if (id == null || id == costing.channelId || !mounted) return;
    await context.push(SimulationRoutes.withChannel(simulation.info.id, id));
  }

  void _openUpdate(Simulation simulation) =>
      unawaited(context.push(SimulationRoutes.update(simulation.info.id)));

  /// Fica na tela até a próxima ação (RN-M003-04).
  String? _error;
  bool _approving = false;

  @override
  void dispose() {
    for (final subscription in _registry) {
      unawaited(subscription.cancel());
    }
    _cubit.close();
    super.dispose();
  }

  void _toast(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _setStatus(
    Simulation simulation,
    SimulationStatus status,
  ) async {
    setState(() {
      _error = null;
      _approving = status == SimulationStatus.approved;
    });
    final result = await _cubit.setStatus(simulation, status);
    if (result == null || !mounted) return;
    setState(() => _approving = false);
    switch (result.error) {
      case null:
        _toast(
          status == SimulationStatus.approved
              ? 'Simulação aprovada.'
              : 'Simulação em análise.',
        );
      case AppErrorCode.notFound:
        _leave('Este registro foi excluído.');
      case final code:
        setState(() => _error = code.message);
        // Relê: pode ter sido alterada, ou já ter gravado.
        if (code == AppErrorCode.conflict ||
            code == AppErrorCode.unknownResult) {
          await _cubit.refresh();
        }
    }
  }

  void _leave(String message) {
    _toast(message);
    context.go(SimulationRoutes.list);
  }

  Future<void> _remove(Simulation simulation) async {
    final note = await widget.slots?.deleteNote(simulation.info.id);
    if (!mounted) return;
    final confirmed = await showCfConfirm(
      context,
      title: 'Excluir a simulação ${simulation.snapshot.details.name}?',
      message: [
        'Ela some do histórico, e isso não pode ser desfeito.',
        ?note,
      ].join(' '),
      confirmLabel: 'Excluir simulação',
      cancelLabel: 'Manter',
      kind: CfConfirmKind.destructive,
    );
    if (!confirmed || !mounted) return;
    setState(() => _error = null);
    final result = await _cubit.remove(simulation);
    if (result == null || !mounted) return;
    switch (result.error) {
      case null || AppErrorCode.notFound:
        _leave('Simulação excluída.');
      case final code:
        setState(() => _error = code.message);
        // Se já não existe, a releitura mostra.
        if (code == AppErrorCode.unknownResult) await _cubit.refresh();
    }
  }

  Future<void> _actions() async {
    final simulation = _cubit.state.record;
    if (simulation == null) return;
    final action = await showCfActionSheet<_Action>(
      context,
      title: simulation.snapshot.details.name,
      actions: [
        if (simulation.snapshot.details.status == SimulationStatus.approved)
          const CfAction(
            value: _Action.review,
            label: 'Voltar para Em análise',
            icon: AppIcons.waiting,
          ),
        if (_pending(simulation) != null)
          const CfAction(
            value: _Action.update,
            label: 'Atualizar parâmetros',
            icon: AppIcons.update,
          ),
        const CfAction(
          value: _Action.create,
          label: 'Nova simulação',
          icon: AppIcons.add,
        ),
        const CfAction(
          value: _Action.duplicate,
          label: 'Duplicar',
          icon: AppIcons.duplicate,
        ),
        const CfAction(
          value: _Action.compare,
          label: 'Comparar com outras',
          icon: AppIcons.compare,
        ),
        const CfAction(
          value: _Action.remove,
          label: 'Excluir',
          icon: AppIcons.delete,
          danger: true,
        ),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _Action.review:
        await _setStatus(simulation, SimulationStatus.underReview);
      case _Action.update:
        _openUpdate(simulation);
      case _Action.create:
        await openNewSimulation(context, widget.deps);
      case _Action.duplicate:
        await context.push(SimulationRoutes.copy(simulation.info.id));
      case _Action.compare:
        widget.selection.start(simulation.info.id);
        context.go(SimulationRoutes.list);
      case _Action.remove:
        await _remove(simulation);
    }
  }

  /// "Editar" fica visível, ao lado de "Aprovar" quando em análise. Com a
  /// fonte ampliada, um embaixo do outro.
  Widget _primary(Simulation simulation) {
    final buttons = [
      if (simulation.snapshot.details.status == SimulationStatus.underReview)
        CfButton(
          label: 'Aprovar',
          icon: AppIcons.done,
          loading: _approving,
          onPressed: () => _setStatus(simulation, SimulationStatus.approved),
        ),
      CfButton(
        label: 'Editar',
        icon: AppIcons.adjusted,
        variant: CfButtonVariant.secondary,
        onPressed: () =>
            context.push(SimulationRoutes.edit(simulation.info.id)),
      ),
    ];
    return _sideBySide(buttons);
  }

  Widget _secondary(Simulation simulation) {
    final details = simulation.snapshot.details;
    final costing = simulation.snapshot.costing;
    final test = CfButton(
      label: 'Testar um preço',
      variant: CfButtonVariant.secondary,
      // Com os valores salvos, não com os cadastros de hoje.
      onPressed: () => openPriceTest(context, (
        name: details.name,
        channelName: costing.channelName,
        unitCost: costing.cost.unitCost,
        quote: costing.quote,
        rulesVersion: costing.rulesVersion,
        fees: SaleFees(
          commission: costing.commission,
          tax: costing.tax,
          fixedFee: costing.fixedFee,
          fixedFeeBasis: costing.fixedFeeBasis,
          unitsPerOrder: costing.unitsPerOrder,
        ),
      )),
    );
    final compare = CfButton(
      label: 'Comparar canais',
      variant: CfButtonVariant.secondary,
      onPressed: () => _compare(simulation),
    );
    return _sideBySide([test, compare]);
  }

  /// Com a fonte ampliada, um embaixo do outro.
  Widget _sideBySide(List<Widget> buttons) =>
      isLargeText(context) || buttons.length == 1
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: buttons,
        )
      : Row(
          spacing: AppSpacing.sm,
          children: [for (final button in buttons) Expanded(child: button)],
        );

  String _authorship(Simulation simulation) {
    final info = simulation.info;
    String line(String verb, String? who, String at) =>
        '$verb ${who == null ? '' : 'por $who '}em ${formatDate(at)}';
    return [
      line('Criada', info.createdBy, info.createdAt),
      if (info.version > 1) line('Atualizada', info.updatedBy, info.updatedAt),
    ].join('\n');
  }

  List<Widget> _content(BuildContext context, Simulation simulation) {
    final details = simulation.snapshot.details;
    final costing = simulation.snapshot.costing;
    final secondary = AppText.support.copyWith(
      color: context.colors.textSecondary,
    );
    const gap = SizedBox(height: AppSpacing.lg);
    final description = details.description;
    final notes = details.notes;
    final extras = details.extraCostsDescription;

    return [
      if (_error case final error?) ...[
        CfNote(kind: CfNoteKind.error, message: error),
        gap,
      ],
      Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        children: [
          simulationStatus(details.status),
          Text(
            [
              formatDate(simulation.info.createdAt),
              costing.channelName,
              piecesLabel(costing.pieces),
            ].join(' · '),
            style: secondary,
          ),
        ],
      ),
      gap,
      ResultHeadline(price: costing.quote.suggested.price),
      gap,
      ResultRuler(unitCost: costing.cost.unitCost, quote: costing.quote),
      const SizedBox(height: AppSpacing.sm),
      DiscountRoom(quote: costing.quote),
      gap,
      _primary(simulation),
      gap,
      if (_pending(simulation) case final texts?) ...[
        CfNote(
          kind: CfNoteKind.warning,
          message: texts.join(' '),
          actionLabel: 'Ver o que mudou',
          onAction: () => _openUpdate(simulation),
        ),
        gap,
      ],
      _secondary(simulation),
      gap,
      if (widget.slots case final slots?) ...[slots.section(simulation), gap],
      ResultAmounts(quote: costing.quote, pieces: costing.pieces),
      const SizedBox(height: AppSpacing.xl),
      CostComposition(cost: costing.cost),
      if (description != null) textSection(context, 'Descrição', description),
      ...simulationData(context, costing),
      if (extras != null)
        textSection(context, 'Descrição dos outros custos', extras),
      if (notes != null) textSection(context, 'Observações', notes),
      gap,
      Text(_authorship(simulation), style: secondary),
    ];
  }

  @override
  Widget build(BuildContext context) => RecordDetailScaffold<Simulation>(
    cubit: _cubit,
    title: 'Simulação',
    titleOf: (simulation) => simulation.snapshot.details.name,
    errorTitle: 'Não foi possível carregar a simulação',
    missingTitle: 'Esta simulação não existe mais',
    actions: [
      IconButton(
        onPressed: _actions,
        tooltip: 'Ações da simulação',
        icon: const Icon(AppIcons.actions),
      ),
    ],
    backLabel: 'Ver as simulações',
    onBack: () => context.go(SimulationRoutes.list),
    builder: _content,
  );
}
