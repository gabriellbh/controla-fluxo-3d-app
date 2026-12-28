import 'package:flutter/material.dart' hide MaterialType;
import 'package:go_router/go_router.dart';

import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/forms/form_loader.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../../../shared/forms/record_form_scaffold.dart';
import '../../domain/material_type.dart';
import '../materials_area.dart';

typedef _Values = ({String name, ParseResult cost});

final _maxCost = Decimal('999999999999');

_Values _valuesOf(MaterialType? type) =>
    (name: type?.name ?? '', cost: ParsedDecimal(type?.defaultCostPerKg));

/// Novo tipo, sem [id], ou edição.
class MaterialTypeFormPage extends StatelessWidget {
  const MaterialTypeFormPage({required this.deps, this.id, super.key});

  final MaterialsDeps deps;
  final String? id;

  @override
  Widget build(BuildContext context) {
    final id = this.id;
    if (id == null) return _Form(deps: deps);
    return FormLoader<MaterialType>(
      load: () => deps.types.find(id),
      errorTitle: 'Não foi possível carregar o tipo',
      missingTitle: 'Este tipo não existe mais',
      backLabel: 'Ver os tipos',
      onBack: () => context.go(MaterialRoutes.types),
      builder: (context, type) => _Form(deps: deps, original: type),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.deps, this.original});

  final MaterialsDeps deps;
  final MaterialType? original;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _cubit = RecordFormCubit<_Values>(
    initial: _valuesOf(widget.original),
    target: widget.original?.info.target,
    save: _save,
    validate: _validate,
    reload: _reload,
    fieldErrors: (code) =>
        code == AppErrorCode.duplicate ? {'name': code.message} : null,
  );

  final _name = TextEditingController();
  // Os centavos sempre, e até 6 casas.
  final _cost = DecimalFieldController(decimals: 6, minDecimals: 2);
  final _focus = {'name': FocusNode(), 'cost': FocusNode()};

  @override
  void initState() {
    super.initState();
    _fill(_cubit.state.values);
  }

  @override
  void dispose() {
    _name.dispose();
    _cost.dispose();
    for (final node in _focus.values) {
      node.dispose();
    }
    _cubit.close();
    super.dispose();
  }

  Map<String, String> _validate(_Values values) => {
    'name': ?textError(values.name, required: true, maxLength: 100),
    'cost': ?decimalError(values.cost, decimals: 6, max: _maxCost),
  };

  Future<String> _save(_Values values, RecordTarget? target) {
    final input = (
      name: values.name,
      defaultCostPerKg: (values.cost as ParsedDecimal).value,
    );
    return target == null
        ? widget.deps.types.create(input)
        : widget.deps.types.update(target, input);
  }

  Future<(_Values, RecordTarget)> _reload() async {
    final type = await widget.deps.types.find(widget.original!.info.id);
    return (_valuesOf(type), type.info.target);
  }

  void _fill(_Values values) {
    _name.text = values.name;
    final cost = values.cost;
    _cost.decimal = cost is ParsedDecimal ? cost.value : null;
  }

  void _change(String field) => _cubit.change((
    name: _name.text.trim(),
    cost: _cost.parsed,
  ), field: field);

  String _help(ParseResult cost) {
    const use = 'Usado quando nenhum rolo é escolhido na simulação.';
    if (cost is! ParsedDecimal || cost.value == null) return use;
    final perGram = divideDecimals(cost.value!, Decimal('1000'));
    return '$use Equivale a ${formatCostPerGram(perGram)}.';
  }

  @override
  Widget build(BuildContext context) => RecordFormScaffold<_Values>(
    cubit: _cubit,
    forms: widget.deps.forms,
    focusNodes: _focus,
    onReload: _fill,
    texts: (
      title: widget.original?.name ?? 'Novo tipo',
      submit: 'Salvar tipo',
      saved: 'Tipo salvo.',
      failed: 'O tipo não foi salvo.',
      unknown: 'Não sabemos se o tipo foi salvo',
    ),
    // Salvo, abre o detalhe.
    onSaved: (context, id) => widget.original == null
        ? context.pushReplacement(MaterialRoutes.type(id))
        : context.pop(),
    onDeleted: (context) => context.go(MaterialRoutes.types),
    onViewList: (context) => context.go(MaterialRoutes.types),
    fields: (context, state) => [
      CfField(
        label: 'Nome do tipo',
        controller: _name,
        focusNode: _focus['name'],
        error: state.errors['name'],
        maxLength: 100,
        onChanged: (_) => _change('name'),
      ),
      DecimalField.money(
        label: 'Custo padrão por quilo',
        unit: '/kg',
        optional: true,
        controller: _cost,
        focusNode: _focus['cost'],
        error: state.errors['cost'],
        help: _help(state.values.cost),
        textInputAction: TextInputAction.done,
        onChanged: (_) => _change('cost'),
      ),
    ],
  );
}
