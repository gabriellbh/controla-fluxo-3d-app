import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../domain/settings.dart';
import '../../domain/settings_rules.dart';
import '../category_form.dart';
import '../settings_area.dart';

typedef MaintenanceValues = ({
  MaintenanceMode mode,
  ParseResult costPerHour,
  ParseResult monthlyBudget,
  ParseResult monthlyHours,
});

const _pairMessage =
    'Preencha o orçamento e as horas, ou deixe os dois vazios.';
const _unused = 'não usado agora';
const _focusable = ['costPerHour', 'monthlyBudget', 'monthlyHours'];

MaintenanceValues _valuesOf(MaintenanceInput m) => (
  mode: m.mode,
  costPerHour: ParsedDecimal(m.costPerHour),
  monthlyBudget: ParsedDecimal(m.monthlyBudget),
  monthlyHours: ParsedDecimal(
    m.monthlyHours == null ? null : Decimal('${m.monthlyHours}'),
  ),
);

Decimal? _value(ParseResult parsed) =>
    parsed is ParsedDecimal ? parsed.value : null;

int? _hours(ParseResult parsed) {
  final value = _value(parsed);
  return value == null ? null : int.parse(value.value);
}

/// Orçamento e horas vão juntos: o erro fica no que está vazio.
({String? budget, String? hours}) _pairErrors(MaintenanceValues values) {
  final budget = values.monthlyBudget;
  final hours = values.monthlyHours;
  if (budget is! ParsedDecimal || hours is! ParsedDecimal) {
    return (budget: null, hours: null);
  }
  return (
    budget: budget.value == null && hours.value != null ? _pairMessage : null,
    hours: hours.value == null && budget.value != null ? _pairMessage : null,
  );
}

/// Os dois modos são sempre validados (RN-006-10), na ordem da tela.
Map<String, String> _validate(MaintenanceValues values) {
  final pair = _pairErrors(values);
  final cost = {
    'costPerHour': ?decimalError(
      values.costPerHour,
      decimals: 4,
      max: Decimal('999999.9999'),
    ),
  };
  final budget = {
    'monthlyBudget':
        ?(decimalError(
          values.monthlyBudget,
          decimals: 2,
          max: Decimal('9999999999.99'),
        ) ??
        pair.budget),
    'monthlyHours':
        ?(decimalError(
          values.monthlyHours,
          decimals: 0,
          positive: true,
          max: Decimal('999999'),
        ) ??
        pair.hours),
  };
  return values.mode == MaintenanceMode.direct
      ? {...cost, ...budget}
      : {...budget, ...cost};
}

class MaintenanceFormPage extends StatelessWidget {
  const MaintenanceFormPage({required this.deps, this.focus, super.key});

  final SettingsDeps deps;
  final String? focus;

  @override
  Widget build(BuildContext context) => CategoryLoader(
    deps: deps,
    builder: (context, settings) => _Form(
      deps: deps,
      settings: settings,
      focus: _focusable.contains(focus) ? focus : null,
    ),
  );
}

class _Form extends StatefulWidget {
  const _Form({required this.deps, required this.settings, this.focus});

  final SettingsDeps deps;
  final Settings settings;
  final String? focus;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _cubit = RecordFormCubit<MaintenanceValues>(
    initial: _valuesOf(widget.settings.maintenance),
    target: widget.settings.info.target,
    save: _save,
    validate: _check,
    reload: _reload,
  );

  final _cost = DecimalFieldController(decimals: 4, minDecimals: 2);
  final _budget = DecimalFieldController(decimals: 2);
  final _monthlyHours = DecimalFieldController(decimals: 0);
  final _focus = {for (final field in _focusable) field: FocusNode()};
  late MaintenanceMode _mode;
  bool _watch = false;

  @override
  void initState() {
    super.initState();
    _fill(_cubit.state.values);
    final field = widget.focus;
    if (field != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _focus[field]!.requestFocus(),
      );
    }
  }

  @override
  void dispose() {
    _cost.dispose();
    _budget.dispose();
    _monthlyHours.dispose();
    for (final node in _focus.values) {
      node.dispose();
    }
    _cubit.close();
    super.dispose();
  }

  Map<String, String> _check(MaintenanceValues values) {
    _watch = true;
    return _validate(values);
  }

  Future<String> _save(MaintenanceValues values, RecordTarget? target) async {
    await widget.deps.settings.saveMaintenance(target!, (
      mode: values.mode,
      costPerHour: _value(values.costPerHour),
      monthlyBudget: _value(values.monthlyBudget),
      monthlyHours: _hours(values.monthlyHours),
    ));
    return target.id;
  }

  Future<(MaintenanceValues, RecordTarget)> _reload() async {
    final settings = await widget.deps.settings.get();
    return (_valuesOf(settings.maintenance), settings.info.target);
  }

  void _fill(MaintenanceValues values) {
    _mode = values.mode;
    _cost.decimal = _value(values.costPerHour);
    _budget.decimal = _value(values.monthlyBudget);
    _monthlyHours.decimal = _value(values.monthlyHours);
  }

  void _change(String field) {
    final MaintenanceValues values = (
      mode: _mode,
      costPerHour: _cost.parsed,
      monthlyBudget: _budget.parsed,
      monthlyHours: _monthlyHours.parsed,
    );
    _cubit.change(values, field: field);
    if (!_watch) return;
    final pair = _pairErrors(values);
    if (field == 'monthlyBudget') {
      _cubit.setError('monthlyHours', pair.hours);
    } else if (field == 'monthlyHours') {
      _cubit.setError('monthlyBudget', pair.budget);
    }
  }

  // Chaves fixas: trocar o modo reordena sem perder o foco nem o digitado.

  Widget _costField(RecordFormState<MaintenanceValues> state) {
    final unused = _mode != MaintenanceMode.direct;
    return DecimalField.money(
      key: const ValueKey('costPerHour'),
      label: unused ? 'Valor por hora, $_unused' : 'Valor por hora',
      unit: '/h',
      controller: _cost,
      focusNode: _focus['costPerHour'],
      error: state.errors['costPerHour'],
      help: unused ? 'Fica guardado caso você troque o modo.' : null,
      onChanged: (_) => _change('costPerHour'),
    );
  }

  List<Widget> _budgetFields(RecordFormState<MaintenanceValues> state) {
    final unused = _mode != MaintenanceMode.budget;
    final suffix = unused ? ', $_unused' : '';
    return [
      DecimalField.money(
        key: const ValueKey('monthlyBudget'),
        label: 'Orçamento por mês$suffix',
        controller: _budget,
        focusNode: _focus['monthlyBudget'],
        error: state.errors['monthlyBudget'],
        onChanged: (_) => _change('monthlyBudget'),
      ),
      DecimalField(
        key: const ValueKey('monthlyHours'),
        label: 'Horas de impressão por mês$suffix',
        unit: 'h',
        controller: _monthlyHours,
        focusNode: _focus['monthlyHours'],
        error: state.errors['monthlyHours'],
        help: unused ? 'Fica guardado caso você troque o modo.' : null,
        onChanged: (_) => _change('monthlyHours'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => CategoryFormScaffold<MaintenanceValues>(
    deps: widget.deps,
    cubit: _cubit,
    title: 'Manutenção',
    saved: 'Manutenção salva.',
    failed: 'A manutenção não foi salva.',
    unknown: 'Não sabemos se a manutenção foi salva',
    focusNodes: _focus,
    onReload: (values) => setState(() => _fill(values)),
    fields: (context, state) => [
      Column(
        key: const ValueKey('mode'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text('Como calcular', style: AppText.label),
          CfSegmented<MaintenanceMode>(
            options: const {
              MaintenanceMode.budget: 'Orçamento por mês',
              MaintenanceMode.direct: 'Valor por hora',
            },
            value: _mode,
            onChanged: (mode) {
              setState(() => _mode = mode);
              _change('mode');
            },
          ),
        ],
      ),
      if (_mode == MaintenanceMode.budget) ...[
        ..._budgetFields(state),
        _BudgetBox(
          key: const ValueKey('preview'),
          budget: _value(state.values.monthlyBudget),
          hours: _hours(state.values.monthlyHours),
        ),
        const Divider(key: ValueKey('divider')),
        _costField(state),
      ] else ...[
        _costField(state),
        const Divider(key: ValueKey('divider')),
        ..._budgetFields(state),
      ],
    ],
  );
}

/// `orçamento ÷ horas`, enquanto se digita (CA-M006-01).
class _BudgetBox extends StatelessWidget {
  const _BudgetBox({required this.budget, required this.hours, super.key});

  final Decimal? budget;
  final int? hours;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final secondary = AppText.support.copyWith(color: c.textSecondary);
    final value = budgetPerHour(budget, hours);
    final formatted = formatCostPerHour(value);
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: AppRadius.medium,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Vale para as simulações', style: secondary),
              Text(
                formatted,
                semanticsLabel: spokenText(formatted),
                style: AppText.title.copyWith(color: c.text),
              ),
              Text(
                value == null
                    ? 'Informe o orçamento e as horas mensais.'
                    : '${formatMoney(budget)} ÷ ${formatHours(hours)}',
                style: secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
