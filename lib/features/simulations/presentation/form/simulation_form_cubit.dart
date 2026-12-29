import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_error.dart';
import '../../../../core/records.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../../channels/domain/channel.dart';
import '../../domain/keep_saved_result.dart';
import '../../domain/load_sources.dart';
import '../../domain/parameter_update.dart';
import '../../domain/saved_values.dart';
import '../../domain/simulate.dart';
import '../../domain/simulation.dart';
import '../../domain/simulation_repository.dart';
import '../../domain/snapshot.dart';
import 'simulation_values.dart';

enum SimulationSection { piece, print, energy, work, channel }

/// Os cadastros lidos: em dia, sendo relidos, ou velhos porque a releitura
/// falhou.
enum SourcesStatus { ready, refreshing, stale }

/// O canal e os ajustes de antes de uma troca que os descartou.
typedef ChannelUndo = ({SimulationValues before, String channelName});

final class SimulationFormState {
  const SimulationFormState({
    required this.form,
    required this.registry,
    required this.sources,
    required this.calculation,
    required this.fieldErrors,
    this.sourcesStatus = SourcesStatus.ready,
    this.openSections = const {SimulationSection.print},
    this.channelUndo,
  });

  final RecordFormState<SimulationValues> form;

  /// Os cadastros de hoje.
  final SimulationSources registry;

  /// O que o cálculo e as escolhas usam: com um registro aberto, os cadastros
  /// com os valores salvos por cima ([EffectiveSources]).
  final SimulationSources sources;
  final Calculation calculation;

  /// Textos que o cálculo não aceita, por campo.
  final Map<String, String> fieldErrors;
  final SourcesStatus sourcesStatus;
  final Set<SimulationSection> openSections;
  final ChannelUndo? channelUndo;

  SimulationValues get values => form.values;
}

/// O formulário de [original]: edição, ou cópia quando não é para gravar nele.
typedef OpenedSimulation = ({Simulation simulation, bool editing});

/// O formulário da simulação: o cálculo acompanha cada alteração, e o envio é
/// o de um cadastro.
class SimulationFormCubit extends Cubit<SimulationFormState> {
  SimulationFormCubit({
    required SimulationSources sources,
    required SimulationValues initial,
    required this._load,
    required this._simulations,
    required RecordChanges changes,
    SimulationValues? restored,
    Set<SimulationSection> openSections = const {SimulationSection.print},
    OpenedSimulation? opened,
  }) : _original = opened?.simulation,
       editing = opened?.editing ?? false,
       super(
         _compute(
           RecordFormState(initial: initial, values: restored ?? initial),
           sources,
           original: opened?.simulation,
           open: openSections,
         ),
       ) {
    form = RecordFormCubit<SimulationValues>(
      initial: initial,
      target: editing ? _original!.info.target : null,
      save: (_, target) => target == null
          ? _simulations.create(_snapshot!)
          : _simulations.update(target, _snapshot!),
      reload: editing ? _reload : null,
      validate: textErrors,
    );
    if (restored != null) form.change(restored);
    _formStates = form.stream.listen(_onForm);
    for (final entity in const [
      'printer',
      'materialType',
      'roll',
      'channel',
      'settings',
    ]) {
      _changes.add(
        changes.of(entity).listen((_) => unawaited(refreshSources())),
      );
    }
  }

  final LoadSources _load;
  final SimulationRepository _simulations;
  final bool editing;

  /// O registro aberto, de onde saem os valores salvos.
  Simulation? _original;

  /// A situação é mantida pela edição.
  SimulationStatus? get status => _original?.snapshot.details.status;

  Future<(SimulationValues, RecordTarget)> _reload() async {
    // Em sequência: em paralelo, o erro viria embrulhado.
    final fresh = await _simulations.find(_original!.info.id);
    final sources = await _load();
    _original = fresh;
    emit(_with(registry: sources));
    return (SimulationValues.fromSaved(fresh), fresh.info.target);
  }

  /// O envio e os resultados dele.
  late final RecordFormCubit<SimulationValues> form;
  late final StreamSubscription<RecordFormState<SimulationValues>> _formStates;
  final _changes = <StreamSubscription<RecordChange>>[];
  SimulationSnapshot? _snapshot;
  int _read = 0;

  static SimulationFormState _compute(
    RecordFormState<SimulationValues> form,
    SimulationSources registry, {
    Simulation? original,
    SourcesStatus status = SourcesStatus.ready,
    Set<SimulationSection> open = const {SimulationSection.print},
    ChannelUndo? undo,
  }) {
    final read = readValues(form.values);
    final saved = form.values.saved;
    final sources = saved == null
        ? registry
        : withSaved(read.draft, registry, saved);
    var calculation = simulate(read.draft, sources);
    // Sem mudança, o resultado salvo é mantido (RN-009-04).
    if (original != null) {
      calculation = keepSavedResult(
        calculation,
        read.draft,
        original.snapshot.costing,
      );
    }
    return SimulationFormState(
      form: form,
      registry: registry,
      sources: sources,
      calculation: calculation,
      // Unidades por pedido só está na tela com a taxa por pedido.
      fieldErrors: {
        for (final MapEntry(:key, :value) in read.errors.entries)
          if (key != 'unitsPerOrder' ||
              calculation.terms.fixedFeeBasis == FixedFeeBasis.perOrder)
            key: value,
      },
      sourcesStatus: status,
      openSections: open,
      channelUndo: undo,
    );
  }

  SimulationFormState _with({
    RecordFormState<SimulationValues>? formState,
    SimulationSources? registry,
    SourcesStatus? status,
    Set<SimulationSection>? open,
    ChannelUndo? Function()? undo,
  }) => _compute(
    formState ?? state.form,
    registry ?? state.registry,
    original: _original,
    status: status ?? state.sourcesStatus,
    open: open ?? state.openSections,
    undo: undo == null ? state.channelUndo : undo(),
  );

  void _onForm(RecordFormState<SimulationValues> next) {
    final failed =
        next.outcome == FormOutcome.failed &&
        next.failure == AppErrorCode.missingReference;
    emit(_with(formState: next));
    // O item que sumiu vira pendência.
    if (failed) unawaited(refreshSources());
  }

  /// [field] tira a mensagem de envio que o campo tinha.
  void change(SimulationValues values, {String? field}) {
    final before = state.values;
    final termsEdited =
        values.channelId == before.channelId &&
        (values.commission != before.commission ||
            values.tax != before.tax ||
            values.fixedFee != before.fixedFee ||
            values.fixedFeeBasis != before.fixedFeeBasis ||
            values.margin != before.margin);
    // Depois de mexer nas taxas, desfazer apagaria o que foi digitado.
    if (termsEdited) emit(_with(undo: () => null));
    form.change(values, field: field);
    emit(_with(formState: form.state));
  }

  /// Leva ao formulário o plano confirmado; só salvar grava (RF-M009-06).
  void applyUpdate(UpdatePlan plan) {
    final values = state.values;
    final draft = plan.draft;
    var next = values.copyWith(
      saved: plan.saved,
      printerId: draft.printerId,
      materials: [
        for (final (index, line) in values.materials.indexed)
          (
            savedLine: draft.materials[index].savedLine,
            materialTypeId: line.materialTypeId,
            rollId: draft.materials[index].rollId,
            weight: line.weight,
          ),
      ],
    );
    // Outro canal no lugar do arquivado descarta taxas e margem (RN-009-20).
    if (draft.channelId != values.channelId) {
      next = next.copyWith(
        channelId: draft.channelId,
        commission: null,
        tax: null,
        fixedFee: null,
        fixedFeeBasis: null,
        margin: null,
      );
    }
    emit(_with(undo: () => null));
    form.change(next);
    emit(_with(formState: form.state));
  }

  void changeChannel(String? id) {
    final before = state.values;
    if (id == before.channelId) return;
    final name = state.sources.channels
        .where((channel) => channel.id == id)
        .firstOrNull
        ?.name;
    emit(
      _with(
        undo: () => before.hasAdjustedTerms && name != null
            ? (before: before, channelName: name)
            : null,
      ),
    );
    form.change(before.withChannel(id));
    emit(_with(formState: form.state));
  }

  /// Restaura o canal e os ajustes, sem mexer no resto.
  void undoChannel() {
    final undo = state.channelUndo;
    if (undo == null) return;
    final before = undo.before;
    emit(_with(undo: () => null));
    change(
      state.values.copyWith(
        channelId: before.channelId,
        commission: before.commission,
        tax: before.tax,
        fixedFee: before.fixedFee,
        fixedFeeBasis: before.fixedFeeBasis,
        margin: before.margin,
      ),
    );
  }

  void toggle(SimulationSection section) => emit(
    _with(
      open: state.openSections.contains(section)
          ? ({...state.openSections}..remove(section))
          : {...state.openSections, section},
    ),
  );

  void open(SimulationSection section) {
    if (state.openSections.contains(section)) return;
    emit(_with(open: {...state.openSections, section}));
  }

  /// A falha mantém os cadastros anteriores, com aviso.
  Future<void> refreshSources() async {
    final request = ++_read;
    emit(_with(status: SourcesStatus.refreshing));
    try {
      final sources = await _load();
      if (isClosed || request != _read) return;
      emit(_with(registry: sources, status: SourcesStatus.ready));
    } on Object {
      if (isClosed || request != _read) return;
      emit(_with(status: SourcesStatus.stale));
    }
  }

  /// Grava o que estava na tela **no toque** (RN-M008-01). `false`: há
  /// pendência, e nada é enviado. [at] é o estado do toque, quando houve uma
  /// pergunta entre ele e o envio; só o nome vem de agora.
  bool save(SimulationStatus status, {SimulationFormState? at}) {
    if (form.state.outcome == FormOutcome.saving) return true;
    final seen = at ?? state;
    final values = seen.values.copyWith(name: state.values.name);
    final snapshot = seen.fieldErrors.isEmpty
        ? toSnapshot(
            detailsOf(values, status),
            readValues(values).draft,
            seen.calculation,
          )
        : null;
    if (snapshot == null) return false;
    _snapshot = snapshot;
    unawaited(form.submit());
    return true;
  }

  @override
  Future<void> close() async {
    for (final subscription in _changes) {
      await subscription.cancel();
    }
    await _formStates.cancel();
    await form.close();
    return super.close();
  }
}
