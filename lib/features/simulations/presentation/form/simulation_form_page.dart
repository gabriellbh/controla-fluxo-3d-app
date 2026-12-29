import 'dart:async';

import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../core/decimal.dart';
import '../../../../core/draft_store.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/forms/form_loader.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../../../shared/forms/record_form_scaffold.dart';
import '../../../pricing/domain/rules_version.dart';
import '../../domain/compare_channels.dart';
import '../../domain/copy_name.dart';
import '../../domain/initial_draft.dart';
import '../../domain/load_sources.dart';
import '../../domain/simulation.dart';
import '../channels/compare_channels_page.dart';
import '../issue_texts.dart';
import '../price_test/price_test_page.dart';
import '../simulations_area.dart';
import '../update/update_page.dart';
import '../update/update_texts.dart';
import '../update_required.dart';
import 'draft_codec.dart';
import 'draft_keeper.dart';
import 'field_ids.dart';
import 'form_view.dart';
import 'leave_dialog.dart';
import 'result_sheet.dart';
import 'save_dialogs.dart';
import 'sections.dart';
import 'simulation_form_cubit.dart';
import 'simulation_values.dart';

typedef _Seed = ({
  SimulationSources sources,
  SimulationValues initial,
  StoredDraft? draft,
  Simulation? original,
});

/// Nova simulação; com [editId], edição de uma salva; com [copyOf], uma nova a
/// partir dela.
class SimulationFormPage extends StatefulWidget {
  const SimulationFormPage({
    required this.deps,
    this.resume = false,
    this.editId,
    this.copyOf,
    this.update = false,
    this.channelId,
    super.key,
  });

  final SimulationsDeps deps;

  /// Abrir com este canal escolhido, ainda sem gravar (RF-M009-09).
  final String? channelId;

  /// Abrir já com "Atualizar parâmetros"; cancelar volta.
  final bool update;

  /// Continuar o rascunho guardado.
  final bool resume;
  final String? editId;
  final String? copyOf;

  @override
  State<SimulationFormPage> createState() => _SimulationFormPageState();
}

class _SimulationFormPageState extends State<SimulationFormPage> {
  late final _load = LoadSources(
    printers: widget.deps.printers,
    types: widget.deps.types,
    rolls: widget.deps.rolls,
    channels: widget.deps.channels,
    settings: widget.deps.settings,
  );

  Future<_Seed> _seed() async {
    if (widget.editId ?? widget.copyOf case final id?) {
      // O registro e os cadastros são relidos a cada abertura.
      // Em sequência: em paralelo, o erro viria embrulhado.
      final original = await widget.deps.simulations.find(id);
      final sources = await _load();
      final values = SimulationValues.fromSaved(original);
      return (
        sources: sources,
        initial: widget.copyOf == null
            ? values
            : values.copyWith(name: copyName(values.name)),
        draft: null,
        original: original,
      );
    }
    final sources = await _load();
    final last = await widget.deps.simulations.lastMaterial();
    return (
      sources: sources,
      initial: SimulationValues.from(initialDraft(sources, last)),
      draft: widget.resume ? await _draft() : null,
      original: null,
    );
  }

  Future<StoredDraft?> _draft() async {
    final account = widget.deps.account();
    if (account == null) return null;
    final data = await widget.deps.drafts.read(account, DraftKind.simulation);
    return data == null ? null : decodeDraft(data);
  }

  @override
  Widget build(BuildContext context) => FormLoader<_Seed>(
    load: _seed,
    errorTitle: 'Não foi possível carregar o formulário',
    missingTitle: widget.editId == null && widget.copyOf == null
        ? 'Os cadastros não estão disponíveis'
        : 'Esta simulação não existe mais',
    backLabel: 'Ver as simulações',
    onBack: () => context.go(SimulationRoutes.list),
    builder: (context, seed) {
      final original = seed.original;
      // Conferido no destino: um endereço direto não passa (DA18).
      if (original != null &&
          !canRecalculate(original.snapshot.costing.rulesVersion)) {
        return UpdateRequired(
          name: original.snapshot.details.name,
          purpose: widget.copyOf == null ? 'editar' : 'duplicar',
          onView: () =>
              context.go(SimulationRoutes.simulation(original.info.id)),
        );
      }
      return SimulationForm(
        deps: widget.deps,
        load: _load,
        sources: seed.sources,
        initial: seed.initial,
        draft: seed.draft,
        update: widget.update,
        channelId: widget.channelId,
        opened: original == null
            ? null
            : (simulation: original, editing: widget.copyOf == null),
      );
    },
  );
}

class SimulationForm extends StatefulWidget {
  const SimulationForm({
    required this.deps,
    required this.load,
    required this.sources,
    required this.initial,
    this.draft,
    this.opened,
    this.update = false,
    this.channelId,
    super.key,
  });

  final bool update;
  final String? channelId;

  final SimulationsDeps deps;
  final OpenedSimulation? opened;
  final LoadSources load;
  final SimulationSources sources;
  final SimulationValues initial;
  final StoredDraft? draft;

  @override
  State<SimulationForm> createState() => SimulationFormViewState();
}

class SimulationFormViewState extends State<SimulationForm> {
  late final SimulationFormCubit cubit = SimulationFormCubit(
    sources: widget.sources,
    initial: widget.initial,
    load: widget.load,
    simulations: widget.deps.simulations,
    changes: widget.deps.changes,
    restored: widget.draft?.values,
    openSections: widget.draft?.openSections ?? const {SimulationSection.print},
    opened: widget.opened,
  );

  /// Só a simulação nova guarda rascunho (RN-M009-02).
  bool get _isNew => widget.opened == null;

  late final _drafts = DraftKeeper(
    store: widget.deps.drafts,
    // Sem conta, nada é gravado nem apagado.
    account: _isNew ? widget.deps.account : () => null,
    stored: widget.draft != null,
  );

  /// Ao ir para segundo plano, o que espera é gravado (CA-M003-05).
  late final _lifecycle = AppLifecycleListener(
    onInactive: _drafts.flush,
    onHide: _drafts.flush,
    onPause: _drafts.flush,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _drafts;
    final channel = widget.channelId;
    if (channel != null &&
        cubit.state.sources.channels.any((item) => item.id == channel)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        cubit.changeChannel(channel);
        unawaited(goTo('channelId'));
      });
    }
    if (widget.update) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_update(leaveOnCancel: true));
      });
    }
  }

  Future<void> _update({bool leaveOnCancel = false}) async {
    final plan = await openUpdatePage(context, cubit);
    if (!mounted) return;
    if (plan == null) {
      if (leaveOnCancel) context.pop();
      return;
    }
    cubit.applyUpdate(plan);
    setState(() => _updated = true);
  }

  /// Uma nota no topo, para não cobrir o botão de salvar.
  bool _updated = false;

  /// O aviso de que os cadastros mudaram, na edição e na cópia.
  Widget? _notice(SimulationFormState state) {
    final plan = pendingPlan(state.values, state.registry);
    if (plan == null) return null;
    final texts = [
      if (plan.changes.isNotEmpty)
        'Os cadastros mudaram desde que esta simulação foi salva.',
      ...archivedTexts(state.values, plan),
    ];
    if (texts.isEmpty) {
      return _updated
          ? Semantics(
              liveRegion: true,
              child: const CfNote(
                kind: CfNoteKind.info,
                fullWidth: true,
                message: 'Parâmetros atualizados. Salve para gravar.',
              ),
            )
          : null;
    }
    return CfNote(
      kind: CfNoteKind.warning,
      fullWidth: true,
      message: texts.join(' '),
      actionLabel: 'Atualizar parâmetros',
      onAction: _update,
    );
  }

  Map<String, Object?> _draftData() {
    final state = cubit.state;
    return encodeDraft((
      values: state.values,
      openSections: state.openSections,
      savedAt: DateTime.now(),
      summary: printSummary(_view(state)),
    ));
  }

  Future<bool> _leave(BuildContext context) async {
    final choice = await showLeaveDialog(context, name: _name);
    switch (choice) {
      case null:
        return false;
      case LeaveChoice.discard:
        await _drafts.discard();
        return true;
      case LeaveChoice.keep:
        _drafts.changed(_draftData, dirty: true);
        if (await _drafts.keep()) return true;
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Não foi possível guardar o rascunho.'),
            ),
          );
        }
        return false;
    }
  }

  // Seção fechada desmonta os campos: controladores e nós ficam aqui.
  final _texts = <String, TextEditingController>{};
  final _focus = <String, FocusNode>{};
  final _anchors = <String, GlobalKey>{};

  /// A pessoa pediu a lista: os campos passam a dizer o que falta.
  bool _reveal = false;
  bool _resultOpen = false;
  Timer? _announce;
  late String? _announced = _announcement(cubit.state);

  /// O texto que os valores pediam na última vez: só a mudança vinda deles
  /// reescreve o controlador, para não desfazer a formatação do campo.
  final _shown = <String, String>{};

  @override
  void dispose() {
    for (final controller in _texts.values) {
      controller.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    _announce?.cancel();
    _lifecycle.dispose();
    _drafts.dispose();
    cubit.close();
    super.dispose();
  }

  /// O que cada controlador deve mostrar.
  String _textOf(String field, SimulationFormState state) {
    final values = state.values;
    final suggestions = state.calculation.suggestions;
    String adjustable(Adjustment<String>? adjustment, Decimal? suggestion) =>
        adjustment?.value ??
        (suggestion == null ? '' : formatFieldNumber(suggestion, 2));
    final parts = field.split('.');
    if (parts.first == 'materials') {
      final index = int.parse(parts[1]);
      return index < values.materials.length
          ? values.materials[index].weight
          : '';
    }
    if (parts.length == 2) {
      final time = switch (parts.first) {
        'printTime' => values.printTime,
        'preparation' => values.preparation,
        'finishing' => values.finishing,
        _ => values.assembly,
      };
      return parts[1] == 'hours' ? time.hours : time.minutes;
    }
    return switch (field) {
      'name' => values.name,
      'description' => values.description,
      'notes' => values.notes,
      'pieces' => values.pieces,
      'extraCosts' => values.extraCosts,
      'extraCostsDescription' => values.extraCostsDescription,
      'unitsPerOrder' => values.unitsPerOrder,
      'markup' => values.markup,
      'averagePower' => adjustable(
        values.averagePower,
        suggestions.averagePower,
      ),
      'failureRate' => adjustable(values.failureRate, suggestions.failureRate),
      'packaging' => adjustable(values.packaging, suggestions.packaging),
      'commission' => adjustable(values.commission, suggestions.commission),
      'tax' => adjustable(values.tax, suggestions.tax),
      'fixedFee' => adjustable(values.fixedFee, suggestions.fixedFee),
      'margin' => adjustable(values.margin, suggestions.margin),
      _ => '',
    };
  }

  TextEditingController _controller(
    String field, [
    TextEditingController Function()? create,
  ]) => _texts.putIfAbsent(field, () {
    final text = _shown[field] = _textOf(field, cubit.state);
    final controller = create?.call() ?? TextEditingController();
    controller.text = text;
    return controller;
  });

  DecimalFieldController _number(String field, {int decimals = 2}) =>
      _controller(field, () => DecimalFieldController(decimals: decimals))
          as DecimalFieldController;

  FocusNode _node(String field) => _focus.putIfAbsent(field, FocusNode.new);

  GlobalKey _anchor(String field) => _anchors.putIfAbsent(field, GlobalKey.new);

  void _sync(SimulationFormState state) {
    for (final MapEntry(key: field, value: controller) in _texts.entries) {
      final wanted = _textOf(field, state);
      if (_shown[field] == wanted) continue;
      _shown[field] = wanted;
      if (controller.text != wanted) controller.text = wanted;
    }
  }

  void _typed(String field, String text, SimulationValues values) {
    _shown[field] = text;
    cubit.change(values, field: field);
  }

  String? errorFor(String field) =>
      cubit.state.fieldErrors[field] ??
      cubit.state.form.errors[field] ??
      listIssues(cubit.state)
          .where((issue) => issue.field == field && (_reveal || issue.always))
          .firstOrNull
          ?.message;

  /// Custo e preço, para o leitor de tela (RN-M008-03).
  String? _announcement(SimulationFormState state) {
    final cost = state.calculation.cost;
    if (cost == null) return null;
    final quote = state.calculation.quote;
    return [
      'Custo por peça ${formatMoney(cost.unitCost)}.',
      if (quote != null)
        'Preço sugerido ${formatMoney(quote.suggested.price)}.',
    ].join(' ');
  }

  /// Só depois de 1 segundo sem mudança.
  void _scheduleAnnouncement(SimulationFormState state) {
    final next = _announcement(state);
    if (next == _announced) return;
    _announced = next;
    _announce?.cancel();
    if (next == null) return;
    _announce = Timer(const Duration(seconds: 1), () {
      if (!mounted) return;
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          next,
          Directionality.of(context),
        ),
      );
    });
  }

  Future<void> showMissing() async {
    final issues = listIssues(cubit.state);
    if (issues.isEmpty) return;
    setState(() => _reveal = true);
    final picked = await showIssuesSheet(context, issues);
    if (picked == null || !mounted) return;
    final shortcut = picked.issue.shortcut;
    if (picked.shortcut && shortcut != null) {
      await openShortcut(shortcut.path);
    } else if (picked.issue.field case final field?) {
      await goTo(field);
    }
  }

  /// O digitado fica: o cadastro abre por cima (RF-M008-06).
  Future<void> openShortcut(String path) async {
    await context.push<void>(path);
    if (mounted) await cubit.refreshSources();
  }

  Future<void> _showResult() async {
    _resultOpen = true;
    final action = await showResultSheet(context, cubit: cubit, view: _view);
    _resultOpen = false;
    if (!mounted) return;
    switch (action) {
      case ResultAction.testPrice:
        await _testPrice();
      case ResultAction.compare:
        await _compare();
      case null:
    }
  }

  String? get _name {
    final name = cubit.state.values.name.trim();
    return name.isEmpty ? null : name;
  }

  Future<void> _testPrice() async {
    final calculation = cubit.state.calculation;
    final cost = calculation.cost;
    final quote = calculation.quote;
    if (cost == null || quote == null) return;
    await openPriceTest(context, (
      name: _name,
      channelName: calculation.channel!.name,
      unitCost: cost.unitCost,
      quote: quote,
      fees: calculation.terms,
      rulesVersion: calculation.rulesVersion,
    ));
  }

  Future<void> _compare() async {
    final state = cubit.state;
    final id = await openChannelComparison(
      context,
      name: _name,
      comparisons: compareChannels(
        readValues(state.values).draft,
        state.sources,
        state.values.saved,
      ),
    );
    if (id == null || !mounted || id == cubit.state.values.channelId) return;
    cubit.changeChannel(id);
    // Onde estão o canal e o desfazer.
    await goTo('channelId');
  }

  /// Abre a seção, espera o quadro, rola e foca.
  Future<void> goTo(String field) async {
    final section = sectionOfField(field);
    // Margem e markup ficam na folha do resultado.
    if (section == null && !_resultOpen) {
      unawaited(_showResult());
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      await Future<void>.delayed(AppMotion.of(context, AppMotion.sheet));
      _focus[field]?.requestFocus();
      return;
    }
    if (section != null) cubit.open(section);
    await WidgetsBinding.instance.endOfFrame;
    // A animação de abrir termina antes de rolar.
    if (!mounted) return;
    await Future<void>.delayed(AppMotion.of(context, AppMotion.section));
    if (!mounted) return;
    final node = _focus[field];
    final target = node?.context ?? _anchors[field]?.currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(target, alignment: 0.1);
    }
    node?.requestFocus();
  }

  SimulationStatus? _saving;

  /// Pendência abre a lista; sem nome, o diálogo continua o salvamento.
  Future<void> _save(SimulationStatus status) async {
    final touched = cubit.state;
    if (touched.calculation.quote == null || touched.fieldErrors.isNotEmpty) {
      return showMissing();
    }
    if (touched.values.name.trim().isEmpty) {
      final name = await askName(context);
      if (name == null || !mounted) return;
      cubit.change(cubit.state.values.copyWith(name: name), field: 'name');
    }
    setState(() => _saving = status);
    if (!cubit.save(status, at: touched)) await showMissing();
  }

  Future<void> _chooseAndSave() async {
    final status = await showStatusSheet(context);
    if (status != null && mounted) await _save(status);
  }

  List<Widget> _actions(
    BuildContext context,
    RecordFormState<SimulationValues> form,
  ) {
    final saving = form.outcome == FormOutcome.saving;
    if (cubit.editing) {
      return [
        CfButton(
          label: 'Salvar alterações',
          loading: saving,
          onPressed: () {
            if (!saving) unawaited(_save(cubit.status!));
          },
        ),
      ];
    }
    if (isLargeText(context)) {
      return [
        CfButton(label: 'Salvar', loading: saving, onPressed: _chooseAndSave),
      ];
    }
    CfButton button(
      String label,
      SimulationStatus status,
      CfButtonVariant variant,
    ) => CfButton(
      label: label,
      variant: variant,
      loading: saving && _saving == status,
      onPressed: () {
        if (!saving) unawaited(_save(status));
      },
    );
    return [
      button(
        'Salvar em análise',
        SimulationStatus.underReview,
        CfButtonVariant.secondary,
      ),
      button(
        'Salvar aprovada',
        SimulationStatus.approved,
        CfButtonVariant.primary,
      ),
    ];
  }

  FormView _view(SimulationFormState state) => FormView(
    cubit: cubit,
    state: state,
    text: _controller,
    number: _number,
    anchor: _anchor,
    focusOf: _node,
    errorFor: errorFor,
    typed: _typed,
    open: openShortcut,
  );

  bool _hasError(SimulationFormState state, SimulationSection section) => [
    ...state.fieldErrors.keys,
    ...state.form.errors.keys,
    for (final issue in listIssues(state))
      if (_reveal || issue.always) ?issue.field,
  ].any((field) => sectionOfField(field) == section);

  Widget _summary(SimulationFormState state, {required bool compact}) {
    final cost = state.calculation.cost;
    final quote = state.calculation.quote;
    final issues = listIssues(state);
    return CfSummaryBar(
      compact: compact,
      missingCount: cost == null ? issues.length : 0,
      note: cost == null || issues.isEmpty
          ? null
          : '${missingTitle(issues.length)} para o preço. Toque para ver.',
      onExpand: issues.isEmpty ? _showResult : showMissing,
      values: [
        CfSummaryValue(
          label: 'Custo por peça',
          value: cost == null ? '—' : formatMoney(cost.unitCost),
        ),
        CfSummaryValue(
          label: 'Preço sugerido',
          value: quote == null ? '—' : formatMoney(quote.suggested.price),
          emphasis: true,
        ),
      ],
    );
  }

  Widget _sections(BuildContext context, SimulationFormState state) {
    final view = _view(state);
    CfAccordionSection section(
      SimulationSection id,
      String title,
      String summary,
      Widget Function() child,
    ) => CfAccordionSection(
      title: title,
      summary: summary,
      open: state.openSections.contains(id),
      hasError: _hasError(state, id),
      onToggle: () => cubit.toggle(id),
      child: state.openSections.contains(id)
          ? child()
          : const SizedBox.shrink(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?_notice(state),
        if (state.sourcesStatus == SourcesStatus.stale)
          CfNote(
            kind: CfNoteKind.warning,
            fullWidth: true,
            message:
                'Não foi possível atualizar os cadastros. Os valores podem '
                'estar desatualizados.',
            actionLabel: 'Tentar novamente',
            onAction: cubit.refreshSources,
          ),
        section(
          SimulationSection.piece,
          'Peça',
          pieceSummary(view),
          () => pieceSection(view),
        ),
        section(
          SimulationSection.print,
          'Impressão',
          printSummary(view),
          () => printSection(context, view),
        ),
        section(
          SimulationSection.energy,
          'Energia e máquina',
          energySummary(view),
          () => energySection(context, view),
        ),
        section(
          SimulationSection.work,
          'Trabalho e extras',
          workSummary(view),
          () => workSection(view),
        ),
        section(
          SimulationSection.channel,
          'Canal',
          channelSummary(view),
          () => channelSection(context, view),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<SimulationFormCubit, SimulationFormState>(
        bloc: cubit,
        listener: (context, state) {
          _sync(state);
          _scheduleAnnouncement(state);
        },
        child: BlocListener<SimulationFormCubit, SimulationFormState>(
          bloc: cubit,
          listenWhen: (before, after) => before.values != after.values,
          listener: (_, state) =>
              _drafts.changed(_draftData, dirty: state.form.dirty),
          child: BlocListener<SimulationFormCubit, SimulationFormState>(
            bloc: cubit,
            listenWhen: (before, after) =>
                before.form.attempt != after.form.attempt &&
                after.form.errors.isNotEmpty,
            listener: (context, state) =>
                unawaited(goTo(state.form.errors.keys.first)),
            child: RecordFormScaffold<SimulationValues>(
              onLeave: _isNew ? _leave : null,
              cubit: cubit.form,
              forms: widget.deps.forms,
              edgeToEdge: true,
              texts: cubit.editing
                  ? (
                      title: 'Editar simulação',
                      submit: 'Salvar alterações',
                      saved: 'Alterações salvas.',
                      failed: 'As alterações não foram salvas.',
                      unknown: 'Não sabemos se as alterações foram salvas',
                    )
                  : (
                      title: 'Nova simulação',
                      submit: 'Salvar',
                      saved: 'Simulação salva.',
                      failed: 'A simulação não foi salva.',
                      unknown: 'Não sabemos se a simulação foi salva',
                    ),
              onSaved: (context, id) {
                if (!cubit.editing) {
                  unawaited(_drafts.discard());
                  context.pushReplacement(SimulationRoutes.simulation(id));
                } else if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(SimulationRoutes.simulation(id));
                }
              },
              onDeleted: (context) => context.go(SimulationRoutes.list),
              onViewList: (context) => context.go(SimulationRoutes.list),
              actions: _actions,
              summary: (_, _, {required compact}) =>
                  BlocBuilder<SimulationFormCubit, SimulationFormState>(
                    bloc: cubit,
                    builder: (_, state) => _summary(state, compact: compact),
                  ),
              fields: (_, _) => [
                BlocBuilder<SimulationFormCubit, SimulationFormState>(
                  bloc: cubit,
                  builder: _sections,
                ),
              ],
            ),
          ),
        ),
      );
}
