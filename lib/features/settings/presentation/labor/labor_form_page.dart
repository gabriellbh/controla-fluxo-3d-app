import 'package:flutter/material.dart';

import '../../../../core/decimal.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../domain/settings.dart';
import '../category_form.dart';
import '../settings_area.dart';

class LaborFormPage extends StatelessWidget {
  const LaborFormPage({required this.deps, super.key});

  final SettingsDeps deps;

  @override
  Widget build(BuildContext context) => CategoryLoader(
    deps: deps,
    builder: (context, settings) => _Form(deps: deps, settings: settings),
  );
}

class _Form extends StatefulWidget {
  const _Form({required this.deps, required this.settings});

  final SettingsDeps deps;
  final Settings settings;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _cubit = RecordFormCubit<ParseResult>(
    initial: ParsedDecimal(widget.settings.labor.costPerHour),
    target: widget.settings.info.target,
    save: _save,
    validate: (value) => {
      'costPerHour': ?decimalError(
        value,
        decimals: 2,
        max: Decimal('999999.99'),
      ),
    },
    reload: _reload,
  );

  late final _controller = DecimalFieldController(decimals: 2);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _fill(_cubit.state.values);
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _cubit.close();
    super.dispose();
  }

  void _fill(ParseResult value) =>
      _controller.decimal = value is ParsedDecimal ? value.value : null;

  Future<String> _save(ParseResult value, RecordTarget? target) async {
    await widget.deps.settings.saveLabor(target!, (
      costPerHour: (value as ParsedDecimal).value,
    ));
    return target.id;
  }

  Future<(ParseResult, RecordTarget)> _reload() async {
    final settings = await widget.deps.settings.get();
    return (ParsedDecimal(settings.labor.costPerHour), settings.info.target);
  }

  @override
  Widget build(BuildContext context) => CategoryFormScaffold<ParseResult>(
    deps: widget.deps,
    cubit: _cubit,
    title: 'Mão de obra',
    saved: 'Mão de obra salva.',
    failed: 'A mão de obra não foi salva.',
    unknown: 'Não sabemos se a mão de obra foi salva',
    focusNodes: {'costPerHour': _focus},
    onReload: _fill,
    fields: (context, state) => [
      DecimalField.money(
        label: 'Valor da hora de trabalho',
        unit: '/h',
        controller: _controller,
        focusNode: _focus,
        error: state.errors['costPerHour'],
        help: 'Multiplica o tempo de preparação, acabamento e montagem.',
        onChanged: (_) =>
            _cubit.change(_controller.parsed, field: 'costPerHour'),
      ),
    ],
  );
}
