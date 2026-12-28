import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/forms/field_pair.dart';
import '../../../../shared/forms/form_loader.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../../../shared/forms/record_form_scaffold.dart';
import '../../../materials/domain/material_type.dart';
import '../../domain/printer.dart';
import '../../domain/printer_rules.dart';
import '../printers_area.dart';
import 'depreciation_box.dart';
import 'printer_form_values.dart';

typedef _Data = ({List<MaterialTypeOption> types, Printer? printer});

/// O campo de cada `?focus=`.
const _focusFields = {
  'purchasePrice': 'price',
  'lifespanHours': 'lifespan',
  'defaultPower': 'power',
};

/// Nova impressora, sem [id], ou edição, já no campo [focus].
class PrinterFormPage extends StatelessWidget {
  const PrinterFormPage({required this.deps, this.id, this.focus, super.key});

  final PrintersDeps deps;
  final String? id;
  final String? focus;

  @override
  Widget build(BuildContext context) => FormLoader<_Data>(
    // Os dois juntos: o formulário só abre com impressora e tipos.
    load: () async {
      final (types, printer) =
          await (
            deps.types.options(),
            id == null ? Future<Printer?>.value() : deps.printers.find(id!),
          ).wait.onError<ParallelWaitError<dynamic, dynamic>>((error, stack) {
            final (first, second) = error.errors as (AsyncError?, AsyncError?);
            // "Não existe mais" vale mais que a falha dos tipos.
            final cause = (second ?? first)!;
            Error.throwWithStackTrace(cause.error, cause.stackTrace);
          });
      return (types: types, printer: printer);
    },
    errorTitle: 'Não foi possível carregar o formulário',
    missingTitle: 'Esta impressora não existe mais',
    backLabel: 'Ver as impressoras',
    onBack: () => context.go(PrinterRoutes.list),
    builder: (context, data) =>
        _Form(deps: deps, data: data, focus: _focusFields[focus]),
  );
}

class _Form extends StatefulWidget {
  const _Form({required this.deps, required this.data, this.focus});

  final PrintersDeps deps;
  final _Data data;
  final String? focus;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final Printer? _original = widget.data.printer;
  late final List<MaterialTypeOption> _types = widget.data.types;
  late final _cubit = RecordFormCubit<PrinterValues>(
    initial: _original == null
        ? const PrinterValues()
        : PrinterValues.of(_original),
    target: _original?.info.target,
    save: _save,
    validate: _validate,
    reload: _reload,
    fieldErrors: _fieldErrors,
  );

  final _name = TextEditingController();
  final _manufacturer = TextEditingController();
  final _model = TextEditingController();
  final _notes = TextEditingController();
  final _price = DecimalFieldController(decimals: 2);
  final _lifespan = DecimalFieldController(decimals: 0);
  final _power = DecimalFieldController(decimals: 2, minDecimals: 0);
  final _maxPower = DecimalFieldController(decimals: 2, minDecimals: 0);
  final _standby = DecimalFieldController(decimals: 2, minDecimals: 0);
  final _maintenance = DecimalFieldController(decimals: 4, minDecimals: 2);
  late final _materials = {
    for (final type in _types)
      type.id: DecimalFieldController(decimals: 2, minDecimals: 0),
  };
  late final _focus = {
    for (final field in [
      'name',
      'manufacturer',
      'model',
      'price',
      'lifespan',
      'power',
      'maxPower',
      for (final type in _types) powerField(type.id),
      'standby',
      'maintenance',
      'notes',
    ])
      field: FocusNode(),
  };

  /// Tipos que o banco já não tem, entre os que receberam potência.
  Set<String> _deleted = const {};
  final _notice = GlobalKey();

  /// A máxima passa a acompanhar as potências depois do primeiro erro.
  bool _watchMax = false;

  @override
  void initState() {
    super.initState();
    _fill(_cubit.state.values);
    final field = widget.focus;
    if (field != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(field));
    }
  }

  /// Rola até o campo antes de dar o foco.
  Future<void> _goTo(String field) async {
    final node = _focus[field];
    final target = node?.context;
    if (node == null || target == null) return;
    await Scrollable.ensureVisible(target, alignment: 0.3);
    if (mounted) node.requestFocus();
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _manufacturer,
      _model,
      _notes,
      _price,
      _lifespan,
      _power,
      _maxPower,
      _standby,
      _maintenance,
      ..._materials.values,
    ]) {
      controller.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    _cubit.close();
    super.dispose();
  }

  Map<String, String>? _fieldErrors(AppErrorCode code) {
    switch (code) {
      case AppErrorCode.duplicate:
        return {'name': code.message};
      // O banco não diz qual: comparar com os tipos de agora.
      case AppErrorCode.missingReference:
        unawaited(_findDeleted());
        return const {};
      case _:
        return null;
    }
  }

  Future<void> _findDeleted() async {
    final filled = _cubit.state.values.materials.keys.toSet();
    final Set<String> deleted;
    try {
      final current = {for (final t in await widget.deps.types.options()) t.id};
      deleted = filled.difference(current);
    } on AppError catch (error) {
      if (mounted) _toast(error.message);
      return;
    }
    if (!mounted) return;
    if (deleted.isEmpty) return _toast(AppErrorCode.missingReference.message);
    setState(() => _deleted = deleted);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notice = _notice.currentContext;
      if (notice != null) unawaited(Scrollable.ensureVisible(notice));
    });
  }

  void _toast(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  /// Excluído e já apagado: o campo deixa de existir.
  bool _visible(MaterialTypeOption type) =>
      !_deleted.contains(type.id) || _materials[type.id]!.text.isNotEmpty;

  Map<String, String> _validate(PrinterValues values) {
    final errors = validatePrinter(
      values,
      typeIds: [for (final type in _types) type.id],
    );
    if (errors['maxPower'] == maxPowerMessage) _watchMax = true;
    return errors;
  }

  Future<String> _save(PrinterValues values, RecordTarget? target) {
    final input = printerInputOf(values);
    return target == null
        ? widget.deps.printers.create(input)
        : widget.deps.printers.update(target, input);
  }

  Future<(PrinterValues, RecordTarget)> _reload() async {
    final printer = await widget.deps.printers.find(_original!.info.id);
    return (PrinterValues.of(printer), printer.info.target);
  }

  void _fill(PrinterValues values) {
    _name.text = values.name;
    _manufacturer.text = values.manufacturer;
    _model.text = values.model;
    _notes.text = values.notes;
    _price.decimal = decimalOf(values.price);
    _lifespan.decimal = decimalOf(values.lifespan);
    _power.decimal = decimalOf(values.power);
    _maxPower.decimal = decimalOf(values.maxPower);
    _standby.decimal = decimalOf(values.standby);
    _maintenance.decimal = decimalOf(values.maintenance);
    for (final MapEntry(key: id, value: controller) in _materials.entries) {
      controller.decimal = decimalOf(
        values.materials[id] ?? const ParsedDecimal(null),
      );
    }
  }

  void _change(String field) {
    final values = PrinterValues(
      name: _name.text.trim(),
      manufacturer: _manufacturer.text.trim(),
      model: _model.text.trim(),
      price: _price.parsed,
      lifespan: _lifespan.parsed,
      power: _power.parsed,
      maxPower: _maxPower.parsed,
      standby: _standby.parsed,
      maintenance: _maintenance.parsed,
      notes: _notes.text.trim(),
      materials: {
        for (final MapEntry(key: id, value: controller) in _materials.entries)
          if (controller.text.trim().isNotEmpty) id: controller.parsed,
      },
    );
    _cubit.change(values, field: field);
    final power =
        field == 'power' || field == 'maxPower' || field.startsWith('power:');
    if (_watchMax && power) _cubit.setError('maxPower', maxPowerError(values));
  }

  Widget _text(
    String field,
    String label,
    TextEditingController controller,
    RecordFormState<PrinterValues> state, {
    int maxLength = 100,
    int maxLines = 1,
  }) => CfField(
    label: label,
    controller: controller,
    focusNode: _focus[field],
    error: state.errors[field],
    maxLength: maxLength,
    maxLines: maxLines,
    onChanged: (_) => _change(field),
  );

  Widget _watts(
    String field,
    String label,
    DecimalFieldController controller,
    RecordFormState<PrinterValues> state,
  ) => DecimalField.power(
    label: label,
    controller: controller,
    optional: true,
    focusNode: _focus[field],
    error: state.errors[field],
    onChanged: (_) => _change(field),
  );

  Widget _section(String title) =>
      Semantics(header: true, child: Text(title, style: AppText.section));

  @override
  Widget build(BuildContext context) => RecordFormScaffold<PrinterValues>(
    cubit: _cubit,
    forms: widget.deps.forms,
    focusNodes: _focus,
    onReload: _fill,
    texts: (
      title: _original == null ? 'Nova impressora' : 'Editar impressora',
      submit: 'Salvar impressora',
      saved: 'Impressora salva.',
      failed: 'A impressora não foi salva.',
      unknown: 'Não sabemos se a impressora foi salva',
    ),
    onSaved: (context, id) => _original == null
        ? context.pushReplacement(PrinterRoutes.printer(id))
        : context.pop(),
    onDeleted: (context) => context.go(PrinterRoutes.list),
    onViewList: (context) => context.go(PrinterRoutes.list),
    fields: (context, state) {
      final types = _types.where(_visible).toList();
      final deleted = [
        for (final type in types)
          if (_deleted.contains(type.id)) type.name,
      ];
      return [
        if (deleted.isNotEmpty)
          CfNote(
            key: _notice,
            kind: CfNoteKind.error,
            message: [
              for (final name in deleted)
                'O tipo $name foi excluído. Apague a potência dele para '
                    'salvar.',
            ].join('\n'),
          ),
        _section('Identificação'),
        _text('name', 'Nome', _name, state),
        _text('manufacturer', 'Fabricante (opcional)', _manufacturer, state),
        _text('model', 'Modelo (opcional)', _model, state),
        _section('Custo e vida útil'),
        DecimalField.money(
          label: 'Valor de aquisição',
          controller: _price,
          optional: true,
          focusNode: _focus['price'],
          error: state.errors['price'],
          onChanged: (_) => _change('price'),
        ),
        DecimalField(
          label: 'Vida útil',
          unit: 'h',
          controller: _lifespan,
          optional: true,
          focusNode: _focus['lifespan'],
          error: state.errors['lifespan'],
          onChanged: (_) => _change('lifespan'),
        ),
        DepreciationBox(
          value: depreciationPerHour(
            decimalOf(state.values.price),
            hoursOf(state.values.lifespan),
          ),
        ),
        _section('Potência e manutenção'),
        FieldPair(
          _watts('power', 'Potência padrão', _power, state),
          _watts('maxPower', 'Potência máxima', _maxPower, state),
        ),
        if (types.isNotEmpty)
          Text(
            'Por material, opcional',
            style: AppText.support.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        for (var i = 0; i < types.length; i += 2)
          FieldPair(
            _material(types[i], state),
            i + 1 < types.length
                ? _material(types[i + 1], state)
                : const SizedBox.shrink(),
          ),
        _watts('standby', 'Potência em standby', _standby, state),
        DecimalField.money(
          label: 'Manutenção por hora',
          unit: '/h',
          controller: _maintenance,
          optional: true,
          focusNode: _focus['maintenance'],
          error: state.errors['maintenance'],
          help: _maintenance.text.trim().isEmpty
              ? 'Usa o valor geral de manutenção.'
              : null,
          onChanged: (_) => _change('maintenance'),
        ),
        _text(
          'notes',
          'Observações (opcional)',
          _notes,
          state,
          maxLength: 2000,
          maxLines: 4,
        ),
      ];
    },
  );

  Widget _material(
    MaterialTypeOption type,
    RecordFormState<PrinterValues> state,
  ) => _watts(powerField(type.id), type.name, _materials[type.id]!, state);
}
