import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../core/sao_paulo.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/date_field.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../domain/settings.dart';
import '../../domain/settings_rules.dart';
import '../category_form.dart';
import '../settings_area.dart';

typedef EnergyValues = ({ParseResult tariff, String? updatedOn, String notes});

const _firstDate = '2000-01-01';
const _tariffMissing = 'Informe o valor do kWh ou apague a data.';
const _dateMissing = 'Informe a data da atualização.';

EnergyValues _valuesOf(EnergyInput energy) => (
  tariff: ParsedDecimal(energy.tariff),
  updatedOn: energy.updatedOn,
  notes: energy.notes ?? '',
);

/// Data sem tarifa, ou tarifa sem data: um erro, no campo que falta.
({String? tariff, String? updatedOn}) _pairErrors(EnergyValues values) {
  final tariff = values.tariff;
  if (tariff is! ParsedDecimal) return (tariff: null, updatedOn: null);
  return (
    tariff: tariff.value == null && values.updatedOn != null
        ? _tariffMissing
        : null,
    updatedOn: tariff.value != null && values.updatedOn == null
        ? _dateMissing
        : null,
  );
}

Map<String, String> _validate(EnergyValues values) {
  final pair = _pairErrors(values);
  return {
    'tariff':
        ?(decimalError(
          values.tariff,
          decimals: 6,
          max: Decimal('999999.999999'),
        ) ??
        pair.tariff),
    'updatedOn':
        ?(dateError(
          values.updatedOn,
          min: _firstDate,
          max: todayInSaoPaulo(),
        ) ??
        pair.updatedOn),
    'notes': ?textError(values.notes, maxLength: 2000),
  };
}

class EnergyFormPage extends StatelessWidget {
  const EnergyFormPage({required this.deps, this.focus, super.key});

  final SettingsDeps deps;
  final String? focus;

  @override
  Widget build(BuildContext context) => CategoryLoader(
    deps: deps,
    builder: (context, settings) =>
        _Form(deps: deps, settings: settings, focusTariff: focus == 'tariff'),
  );
}

class _Form extends StatefulWidget {
  const _Form({
    required this.deps,
    required this.settings,
    required this.focusTariff,
  });

  final SettingsDeps deps;
  final Settings settings;
  final bool focusTariff;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late EnergyInput _saved = widget.settings.energy;
  late final _cubit = RecordFormCubit<EnergyValues>(
    initial: _valuesOf(_saved),
    target: widget.settings.info.target,
    save: _save,
    validate: _check,
    reload: _reload,
  );

  final _tariff = DecimalFieldController(decimals: 6, minDecimals: 2);
  final _notes = TextEditingController();
  final _focus = {
    for (final field in ['tariff', 'updatedOn', 'notes']) field: FocusNode(),
  };
  String? _date;

  /// Data escolhida ou limpa pela pessoa não é mais sugerida (RN-006-09).
  bool _dateChosen = false;
  bool _watch = false;

  @override
  void initState() {
    super.initState();
    _fill(_cubit.state.values);
    if (widget.focusTariff) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _focus['tariff']!.requestFocus(),
      );
    }
  }

  @override
  void dispose() {
    _tariff.dispose();
    _notes.dispose();
    for (final node in _focus.values) {
      node.dispose();
    }
    _cubit.close();
    super.dispose();
  }

  Map<String, String> _check(EnergyValues values) {
    _watch = true;
    return _validate(values);
  }

  Future<String> _save(EnergyValues values, RecordTarget? target) async {
    final tariff = values.tariff as ParsedDecimal;
    await widget.deps.settings.saveEnergy(target!, (
      tariff: tariff.value,
      updatedOn: values.updatedOn,
      notes: values.notes.isEmpty ? null : values.notes,
    ));
    return target.id;
  }

  Future<(EnergyValues, RecordTarget)> _reload() async {
    final settings = await widget.deps.settings.get();
    _saved = settings.energy;
    return (_valuesOf(settings.energy), settings.info.target);
  }

  void _fill(EnergyValues values) {
    final tariff = values.tariff;
    _tariff.decimal = tariff is ParsedDecimal ? tariff.value : null;
    _notes.text = values.notes;
    _date = values.updatedOn;
    _dateChosen = false;
  }

  void _change(String field) {
    if (field == 'tariff' && !_dateChosen) {
      final suggested = suggestTariffDate(
        _tariff.parsed,
        _saved,
        todayInSaoPaulo(),
      );
      if (suggested != _date) setState(() => _date = suggested);
    }
    final EnergyValues values = (
      tariff: _tariff.parsed,
      updatedOn: _date,
      notes: _notes.text.trim(),
    );
    _cubit.change(values, field: field);
    if (!_watch || field == 'notes') return;
    // O par muda junto: mexer em um acerta o erro do outro.
    final pair = _pairErrors(values);
    if (field == 'tariff') _cubit.setError('updatedOn', pair.updatedOn);
    if (field == 'updatedOn') _cubit.setError('tariff', pair.tariff);
  }

  void _pick(String? date) {
    setState(() {
      _date = date;
      _dateChosen = true;
    });
    _change('updatedOn');
  }

  @override
  Widget build(BuildContext context) => CategoryFormScaffold<EnergyValues>(
    deps: widget.deps,
    cubit: _cubit,
    title: 'Energia',
    saved: 'Energia salva.',
    failed: 'A energia não foi salva.',
    unknown: 'Não sabemos se a energia foi salva',
    focusNodes: _focus,
    onReload: (values) => setState(() => _fill(values)),
    fields: (context, state) => [
      DecimalField.money(
        label: 'Tarifa de energia',
        unit: '/kWh',
        controller: _tariff,
        focusNode: _focus['tariff'],
        error: state.errors['tariff'],
        help:
            'Está na sua conta de luz. Some os impostos e divida o total pelo '
            'consumo.',
        onChanged: (_) => _change('tariff'),
      ),
      DateField(
        label: 'Data da tarifa',
        value: _date,
        clearable: true,
        first: _firstDate,
        last: todayInSaoPaulo(),
        error: state.errors['updatedOn'],
        help: 'Ao mudar o valor, sugerimos a data de hoje.',
        onChanged: _pick,
      ),
      Text(
        'Simulações salvas mantêm a tarifa do dia em que foram feitas.',
        style: AppText.support.copyWith(color: context.colors.textSecondary),
      ),
      CfField(
        label: 'Observações (opcional)',
        controller: _notes,
        focusNode: _focus['notes'],
        error: state.errors['notes'],
        maxLength: 2000,
        maxLines: 4,
        onChanged: (_) => _change('notes'),
      ),
    ],
  );
}
