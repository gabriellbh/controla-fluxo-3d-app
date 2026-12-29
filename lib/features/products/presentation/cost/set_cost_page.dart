import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/decimal.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/fields/field_rules.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/forms/form_loader.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../../../shared/forms/record_form_scaffold.dart';
import '../../../pricing/domain/rules_version.dart';
import '../../domain/product.dart';
import '../products_area.dart';
import 'recalculate_page.dart';

/// Digitar o custo descarta a composição, que deixaria de explicá-lo.
class SetCostPage extends StatelessWidget {
  const SetCostPage({required this.deps, required this.id, super.key});

  final ProductsDeps deps;
  final String id;

  @override
  Widget build(BuildContext context) => FormLoader<Product>(
    load: () => deps.products.find(id),
    errorTitle: 'Não foi possível abrir o produto',
    missingTitle: 'Este produto não existe mais',
    backLabel: 'Ver os produtos',
    onBack: () => context.go(ProductRoutes.list),
    builder: (context, product) {
      final rules = product.costing?.rulesVersion;
      return rules != null && !canRecalculate(rules)
          ? newerRules(context, product.name, 'informar o custo')
          : _SetCost(deps: deps, product: product);
    },
  );
}

class _SetCost extends StatefulWidget {
  const _SetCost({required this.deps, required this.product});

  final ProductsDeps deps;
  final Product product;

  @override
  State<_SetCost> createState() => _SetCostState();
}

class _SetCostState extends State<_SetCost> {
  late Product _product = widget.product;
  final _cost = DecimalFieldController(decimals: 6, minDecimals: 2);
  final _focus = FocusNode();

  late final _cubit = RecordFormCubit<ParseResult>(
    initial: _cost.parsed,
    target: widget.product.info.target,
    validate: (value) {
      final error = decimalError(
        value,
        decimals: 6,
        required: true,
        max: Decimal('999999999.999999'),
      );
      return error == null ? const {} : {'unitCost': error};
    },
    save: (value, target) =>
        widget.deps.products.setCost(target!, _cost.decimal!),
    reload: () async {
      _product = await widget.deps.products.find(_product.info.id);
      _cost.decimal = null;
      return (_cost.parsed, _product.info.target);
    },
  );

  @override
  void dispose() {
    _cubit.close();
    _cost.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RecordFormScaffold<ParseResult>(
    cubit: _cubit,
    forms: widget.deps.forms,
    texts: const (
      title: 'Informar custo',
      submit: 'Salvar custo',
      saved: 'Custo informado.',
      failed: 'O custo não foi salvo.',
      unknown: 'Não sabemos se o custo foi salvo',
    ),
    onReload: (_) => setState(() {}),
    onSaved: (context, id) => context.pop(),
    onDeleted: (context) => context.go(ProductRoutes.list),
    onViewList: (context) => context.go(ProductRoutes.list),
    focusNodes: {'unitCost': _focus},
    fields: (context, state) => [
      Text(_product.name),
      CfNote(
        kind: _product.costing == null ? CfNoteKind.info : CfNoteKind.warning,
        message: _product.costing == null
            ? 'O custo anterior continua no histórico.'
            : 'A composição atual será descartada. O custo anterior continua '
                  'no histórico.',
      ),
      CfKeyValue(label: 'Custo atual', value: formatMoney(_product.unitCost)),
      DecimalField.money(
        label: 'Novo custo por peça',
        controller: _cost,
        focusNode: _focus,
        error: state.errors['unitCost'],
        help:
            'Inclua a embalagem no custo ou informe-a em cada venda, nunca '
            'nos dois.',
        onChanged: (_) => _cubit.change(_cost.parsed, field: 'unitCost'),
      ),
    ],
  );
}
