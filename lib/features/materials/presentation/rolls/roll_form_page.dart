import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/decimal.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/records.dart';
import '../../../../core/sao_paulo.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/date_field.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../../shared/forms/field_pair.dart';
import '../../../../shared/forms/form_loader.dart';
import '../../../../shared/forms/missing_record.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../../../shared/forms/record_form_scaffold.dart';
import '../../domain/material_type.dart';
import '../../domain/roll.dart';
import '../../domain/roll_rules.dart';
import '../materials_area.dart';
import 'roll_form_values.dart';
import 'type_picker_sheet.dart';

typedef _Data = ({List<MaterialTypeOption> types, Roll? roll});

/// Novo rolo, duplicar (com [from]) ou editar (com [id]).
class RollFormPage extends StatelessWidget {
  const RollFormPage({required this.deps, this.id, this.from, super.key});

  final MaterialsDeps deps;
  final String? id;
  final String? from;

  @override
  Widget build(BuildContext context) {
    final source = id ?? from;
    void back() => context.go(MaterialRoutes.rolls);
    if (source != null && !isRecordId(source)) {
      return MissingRecordScreen(
        title: 'Este rolo não existe mais',
        backLabel: 'Ver os rolos',
        onBack: back,
      );
    }
    return FormLoader<_Data>(
      load: () async {
        final roll = source == null ? null : await deps.rolls.find(source);
        return (types: await deps.types.options(), roll: roll);
      },
      errorTitle: 'Não foi possível carregar o formulário',
      missingTitle: 'Este rolo não existe mais',
      backLabel: 'Ver os rolos',
      onBack: back,
      builder: (context, data) =>
          _Form(deps: deps, data: data, editing: id != null),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.deps, required this.data, required this.editing});

  final MaterialsDeps deps;
  final _Data data;
  final bool editing;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final Roll? _original = widget.editing ? widget.data.roll : null;
  late List<MaterialTypeOption> _types = widget.data.types;
  late final _cubit = RecordFormCubit<RollValues>(
    initial: _initial(),
    target: _original?.info.target,
    save: _save,
    validate: (values) => validateRoll(values, today: todayInSaoPaulo()),
    reload: _reload,
    fieldErrors: _fieldErrors,
  );

  final _weight = DecimalFieldController(decimals: 2, minDecimals: 0);
  final _price = DecimalFieldController(decimals: 2);
  final _shipping = DecimalFieldController(decimals: 2);
  final _brand = TextEditingController();
  final _color = TextEditingController();
  final _notes = TextEditingController();
  final _focus = {
    for (final field in [
      'weight',
      'price',
      'shipping',
      'brand',
      'color',
      'notes',
    ])
      field: FocusNode(),
  };
  Timer? _announcement;

  /// Duplicar não leva a data da compra (RF-M005-08).
  RollValues _initial() {
    final roll = widget.data.roll;
    if (roll == null) return emptyRoll;
    final values = rollValuesOf(roll);
    return widget.editing
        ? values
        : (
            typeId: values.typeId,
            weight: values.weight,
            price: values.price,
            shipping: values.shipping,
            brand: values.brand,
            color: values.color,
            date: null,
            notes: values.notes,
          );
  }

  @override
  void initState() {
    super.initState();
    _fill(_cubit.state.values);
  }

  @override
  void dispose() {
    _announcement?.cancel();
    for (final controller in [
      _weight,
      _price,
      _shipping,
      _brand,
      _color,
      _notes,
    ]) {
      controller.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    _cubit.close();
    super.dispose();
  }

  /// O tipo foi excluído por outra pessoa: o resto fica como está.
  Map<String, String>? _fieldErrors(AppErrorCode code) {
    if (code != AppErrorCode.missingReference) return null;
    unawaited(_reloadTypes());
    return {'type': 'Este tipo foi excluído. Escolha outro.'};
  }

  Future<void> _reloadTypes() async {
    try {
      final types = await widget.deps.types.options();
      if (mounted) setState(() => _types = types);
    } on AppError {
      // Ficam as opções antigas; salvar de novo repete a mensagem.
    }
  }

  Future<String> _save(RollValues values, RecordTarget? target) {
    final input = rollInputOf(values);
    return target == null
        ? widget.deps.rolls.create(input)
        : widget.deps.rolls.update(target, input);
  }

  Future<(RollValues, RecordTarget)> _reload() async {
    final roll = await widget.deps.rolls.find(_original!.info.id);
    return (rollValuesOf(roll), roll.info.target);
  }

  void _fill(RollValues values) {
    Decimal? number(ParseResult result) =>
        result is ParsedDecimal ? result.value : null;
    _weight.decimal = number(values.weight);
    _price.decimal = number(values.price);
    _shipping.decimal = number(values.shipping);
    _brand.text = values.brand;
    _color.text = values.color;
    _notes.text = values.notes;
  }

  void _change(
    String field, {
    String? typeId,
    String? date,
    bool clearDate = false,
  }) {
    final current = _cubit.state.values;
    final next = (
      typeId: typeId ?? current.typeId,
      weight: _weight.parsed,
      price: _price.parsed,
      shipping: _shipping.parsed,
      brand: _brand.text.trim(),
      color: _color.text.trim(),
      date: clearDate ? null : date ?? current.date,
      notes: _notes.text.trim(),
    );
    _cubit.change(next, field: field);
    final cost = liveCost(next);
    if (cost != liveCost(current)) _announce(cost);
  }

  /// Uma vez, um segundo depois de parar de digitar.
  void _announce(RollCost? cost) {
    _announcement?.cancel();
    if (cost == null) return;
    _announcement = Timer(const Duration(seconds: 1), () {
      final text = _costs(cost)
          .map((item) => '${item.label}: ${spokenText(item.value)}')
          .join(', ');
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          text,
          Directionality.of(context),
        ),
      );
    });
  }

  List<CfSummaryValue> _costs(RollCost? cost) => [
    CfSummaryValue(
      label: 'Custo por quilo',
      value: formatCostPerKg(cost == null ? null : rollCostPerKg(cost)),
      emphasis: true,
    ),
    CfSummaryValue(
      label: 'Por grama',
      value: formatCostPerGram(cost == null ? null : rollCostPerGram(cost)),
    ),
    CfSummaryValue(
      label: 'Total pago',
      value: formatMoney(cost == null ? null : rollTotalCost(cost)),
    ),
  ];

  Future<void> _pickType() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final chosen = await showTypePickerSheet(
      context,
      repository: widget.deps.types,
      options: _types,
      selected: _cubit.state.values.typeId,
    );
    if (chosen == null || !mounted) return;
    if (_typeName(chosen.id) == null) {
      setState(() => _types = [..._types, chosen]);
    }
    _change('type', typeId: chosen.id);
  }

  String? _typeName(String? id) =>
      _types.where((type) => type.id == id).firstOrNull?.name;

  CfField _field(
    String field,
    String label,
    TextEditingController controller,
    RecordFormState<RollValues> state, {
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

  Widget _decimal(
    String field,
    String label,
    DecimalFieldController controller,
    RecordFormState<RollValues> state, {
    bool optional = false,
  }) => DecimalField.money(
    label: label,
    controller: controller,
    optional: optional,
    focusNode: _focus[field],
    error: state.errors[field],
    onChanged: (_) => _change(field),
  );

  @override
  Widget build(BuildContext context) => RecordFormScaffold<RollValues>(
    cubit: _cubit,
    forms: widget.deps.forms,
    focusNodes: _focus,
    onReload: _fill,
    texts: (
      title: widget.editing ? 'Editar rolo' : 'Novo rolo',
      submit: 'Salvar rolo',
      saved: 'Rolo salvo.',
      failed: 'O rolo não foi salvo.',
      unknown: 'Não sabemos se o rolo foi salvo',
    ),
    onSaved: (context, id) => widget.editing
        ? context.pop()
        : context.pushReplacement(MaterialRoutes.roll(id)),
    onDeleted: (context) => context.go(MaterialRoutes.rolls),
    onViewList: (context) => context.go(MaterialRoutes.rolls),
    summary: (context, state, {required compact}) {
      final cost = liveCost(state.values);
      return CfSummaryBar(
        values: _costs(cost),
        compact: compact,
        note: cost == null ? 'Informe o peso e o preço.' : null,
      );
    },
    fields: (context, state) => [
      CfSelectField(
        label: 'Tipo de material',
        value: _typeName(state.values.typeId),
        error: state.errors['type'],
        onTap: _pickType,
      ),
      DecimalField.weight(
        label: 'Peso do filamento',
        controller: _weight,
        focusNode: _focus['weight'],
        error: state.errors['weight'],
        onChanged: (_) => _change('weight'),
      ),
      FieldPair(
        _decimal('price', 'Preço', _price, state),
        _decimal('shipping', 'Frete', _shipping, state, optional: true),
      ),
      const Divider(),
      FieldPair(
        _field('brand', 'Marca (opcional)', _brand, state),
        _field('color', 'Cor (opcional)', _color, state),
      ),
      DateField(
        label: 'Data da compra',
        optional: true,
        value: state.values.date,
        last: todayInSaoPaulo(),
        error: state.errors['date'],
        onChanged: (date) =>
            _change('date', date: date, clearDate: date == null),
      ),
      _field(
        'notes',
        'Observações (opcional)',
        _notes,
        state,
        maxLength: 2000,
        maxLines: 4,
      ),
    ],
  );
}
