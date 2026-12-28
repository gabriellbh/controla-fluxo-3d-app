import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/decimal.dart';
import '../../core/open_forms.dart';
import '../../shared/components/components.dart';
import '../../shared/fields/date_field.dart';
import '../../shared/fields/decimal_field.dart';
import '../../shared/fields/decimal_field_controller.dart';
import '../../shared/fields/field_rules.dart';
import '../../shared/forms/record_form_cubit.dart';
import '../../shared/forms/record_form_scaffold.dart';
import 'sample_repository.dart';

Map<String, String> _validate(SampleValues v) {
  final duration = readDuration(v.hours, v.minutes);
  return {
    'name': ?textError(v.name, required: true, maxLength: 60),
    'price': ?decimalError(
      v.price,
      decimals: 2,
      required: true,
      positive: true,
    ),
    'weight': ?decimalError(v.weight, decimals: 2),
    'duration': ?duration.error,
  };
}

/// Formulário de amostra: cadastra ou edita o registro falso.
class SampleFormPage extends StatefulWidget {
  const SampleFormPage({
    required this.repository,
    required this.forms,
    required this.listPath,
    this.original,
    super.key,
  });

  final SampleRepository repository;
  final OpenForms forms;
  final String listPath;

  /// Ausente na criação.
  final (SampleValues, RecordTarget)? original;

  @override
  State<SampleFormPage> createState() => _SampleFormPageState();
}

class _SampleFormPageState extends State<SampleFormPage> {
  late final SampleValues _initial =
      widget.original?.$1 ?? SampleRepository.empty;

  /// Guardado na abertura: o `go_router` perde o `extra` quando o roteador se
  /// atualiza, como na sessão expirada.
  late final bool _editing;
  late final _cubit = RecordFormCubit<SampleValues>(
    initial: _initial,
    target: widget.original?.$2,
    save: widget.repository.save,
    validate: _validate,
    reload: widget.repository.read,
    fieldErrors: (_) => {'name': 'Já existe um registro com este nome.'},
  );

  final _name = TextEditingController();
  final _price = DecimalFieldController(decimals: 2);
  final _weight = DecimalFieldController(decimals: 2);
  final _hours = TextEditingController();
  final _minutes = TextEditingController();
  final _focus = {
    for (final field in ['name', 'price', 'weight', 'duration'])
      field: FocusNode(),
  };

  @override
  void initState() {
    super.initState();
    // Os dois na abertura, antes de o roteador poder reconstruir a tela.
    _editing = widget.original != null;
    _cubit;
    _fill(_initial);
  }

  void _fill(SampleValues v) {
    Decimal? number(ParseResult result) =>
        result is ParsedDecimal ? result.value : null;
    _name.text = v.name;
    _price.decimal = number(v.price);
    _weight.decimal = number(v.weight);
    _hours.text = v.hours;
    _minutes.text = v.minutes;
  }

  /// Lê os campos; [field] perde o erro ao ser alterado.
  void _change(String field, {String? purchased, bool clearDate = false}) {
    _cubit.change((
      name: _name.text,
      price: _price.parsed,
      weight: _weight.parsed,
      purchased: clearDate ? null : purchased ?? _cubit.state.values.purchased,
      hours: _hours.text,
      minutes: _minutes.text,
    ), field: field);
  }

  @override
  void dispose() {
    for (final controller in [_name, _price, _weight, _hours, _minutes]) {
      controller.dispose();
    }
    for (final node in _focus.values) {
      node.dispose();
    }
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RecordFormScaffold<SampleValues>(
    cubit: _cubit,
    forms: widget.forms,
    focusNodes: _focus,
    onReload: _fill,
    texts: (
      title: _editing ? 'Editar registro' : 'Novo registro',
      submit: 'Salvar registro',
      saved: 'Registro salvo.',
      failed: 'O registro não foi salvo.',
      unknown: 'Não sabemos se o registro foi salvo',
    ),
    onSaved: (context, _) => context.pop(),
    onDeleted: (context) => context.go(widget.listPath),
    onViewList: (context) => context.go(widget.listPath),
    fields: (context, state) => [
      CfField(
        label: 'Nome',
        controller: _name,
        focusNode: _focus['name'],
        error: state.errors['name'],
        onChanged: (_) => _change('name'),
      ),
      DecimalField.money(
        label: 'Preço',
        controller: _price,
        focusNode: _focus['price'],
        error: state.errors['price'],
        onChanged: (_) => _change('price'),
      ),
      DecimalField.weight(
        label: 'Peso',
        controller: _weight,
        focusNode: _focus['weight'],
        optional: true,
        error: state.errors['weight'],
        onChanged: (_) => _change('weight'),
      ),
      DateField(
        label: 'Compra',
        value: state.values.purchased,
        optional: true,
        onChanged: (date) =>
            _change('purchased', purchased: date, clearDate: date == null),
      ),
      CfDurationField(
        label: 'Tempo de impressão (opcional)',
        hours: _hours,
        minutes: _minutes,
        hoursFocus: _focus['duration'],
        error: state.errors['duration'],
        onChanged: () => _change('duration'),
      ),
    ],
  );
}
