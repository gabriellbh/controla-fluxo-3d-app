import 'package:flutter/material.dart';

import '../../../../core/decimal.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../domain/settings.dart';
import '../category_form.dart';
import '../settings_area.dart';

class ProductionFormPage extends StatelessWidget {
  const ProductionFormPage({required this.deps, super.key});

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
    initial: ParsedDecimal(widget.settings.production.failureRate),
    target: widget.settings.info.target,
    save: _save,
    validate: (value) => {
      'failureRate': ?decimalError(
        value,
        decimals: 2,
        required: true,
        max: Decimal('99.99'),
      ),
    },
    reload: _reload,
  );

  late final _controller = DecimalFieldController(decimals: 2, minDecimals: 0);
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
    await widget.deps.settings.saveProduction(target!, (
      failureRate: (value as ParsedDecimal).value!,
    ));
    return target.id;
  }

  Future<(ParseResult, RecordTarget)> _reload() async {
    final settings = await widget.deps.settings.get();
    return (
      ParsedDecimal(settings.production.failureRate),
      settings.info.target,
    );
  }

  @override
  Widget build(BuildContext context) => CategoryFormScaffold<ParseResult>(
    deps: widget.deps,
    cubit: _cubit,
    title: 'Produção',
    saved: 'Produção salva.',
    failed: 'A produção não foi salva.',
    unknown: 'Não sabemos se a produção foi salva',
    focusNodes: {'failureRate': _focus},
    onReload: _fill,
    fields: (context, state) => [
      DecimalField.percent(
        label: 'Reserva para falhas',
        controller: _controller,
        focusNode: _focus,
        error: state.errors['failureRate'],
        help:
            'Cobre peças perdidas. Incide sobre filamento, energia, '
            'depreciação e manutenção.',
        onChanged: (_) =>
            _cubit.change(_controller.parsed, field: 'failureRate'),
      ),
    ],
  );
}
