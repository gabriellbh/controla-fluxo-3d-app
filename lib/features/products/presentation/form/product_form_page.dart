import 'package:flutter/material.dart' hide Simulation;
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/fields/decimal_field_controller.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/forms/field_pair.dart';
import '../../../../shared/forms/form_loader.dart';
import '../../../../shared/forms/record_form_cubit.dart';
import '../../../../shared/forms/record_form_scaffold.dart';
import '../../../pricing/domain/pricing.dart';
import '../../../pricing/domain/rules_version.dart';
import '../../../simulations/domain/load_sources.dart';
import '../../../simulations/domain/simulation.dart';
import '../../../simulations/presentation/form/pick_sheet.dart';
import '../../../simulations/presentation/update_required.dart';
import '../../domain/category.dart';
import '../../domain/channel_fees.dart';
import '../../domain/estimate.dart';
import '../../domain/product.dart';
import '../../domain/product_from.dart';
import '../categories/category_dialog.dart';
import '../categories/category_sheet.dart';
import '../origin/origin_warning.dart';
import '../products_area.dart';
import 'form_fields.dart';
import 'product_values.dart';
import 'technical_fields.dart';

typedef _Opened = ({
  Product? product,
  Simulation? simulation,
  SimulationSources sources,
  List<Category> categories,
});

/// Produto novo, edição ([editId]), cópia ([copyOf]) ou a partir da
/// simulação [simulationId].
class ProductFormPage extends StatelessWidget {
  const ProductFormPage({
    required this.deps,
    this.editId,
    this.copyOf,
    this.simulationId,
    super.key,
  });

  final ProductsDeps deps;
  final String? editId;
  final String? copyOf;
  final String? simulationId;

  Future<_Opened> _load() async {
    final sources = LoadSources(
      printers: deps.printers,
      types: deps.types,
      rolls: deps.rolls,
      channels: deps.channels,
      settings: deps.settings,
    );
    final origin = editId ?? copyOf;
    // Em sequência: uma falha chega com o próprio código.
    final product = origin == null ? null : await deps.products.find(origin);
    final from = simulationId;
    return (
      product: product,
      simulation: from == null ? null : await deps.simulations.find(from),
      sources: await sources(),
      categories: await deps.categories.list(),
    );
  }

  @override
  Widget build(BuildContext context) => FormLoader<_Opened>(
    load: _load,
    errorTitle: 'Não foi possível abrir o produto',
    missingTitle: simulationId == null
        ? 'Este produto não existe mais'
        : 'Esta simulação não existe mais',
    backLabel: 'Ver os produtos',
    onBack: () => context.go(ProductRoutes.list),
    builder: (context, opened) {
      final product = opened.product;
      final costing = product?.costing;
      // Conferido no destino: vale também para o endereço (RN-M010-07).
      if (costing != null && !canRecalculate(costing.rulesVersion)) {
        return UpdateRequired(
          name: product!.name,
          purpose: editId != null ? 'editar' : 'duplicar',
          message:
              'Este produto foi salvo com regras de cálculo mais novas. Você '
              'ainda pode consultá-lo.',
          viewLabel: 'Ver o produto',
          onView: () => context.pop(),
        );
      }
      final simulation = opened.simulation;
      if (simulation != null &&
          !canRecalculate(simulation.snapshot.costing.rulesVersion)) {
        return UpdateRequired(
          name: simulation.snapshot.details.name,
          purpose: 'criar o produto',
          onView: () => context.pop(),
        );
      }
      return _ProductForm(
        deps: deps,
        opened: opened,
        editing: editId != null,
        load: _load,
      );
    },
  );
}

class _ProductForm extends StatefulWidget {
  const _ProductForm({
    required this.deps,
    required this.opened,
    required this.editing,
    required this.load,
  });

  final ProductsDeps deps;
  final _Opened opened;
  final bool editing;
  final Future<_Opened> Function() load;

  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  late SimulationSources _sources = widget.opened.sources;
  late List<Category> _categories = widget.opened.categories;

  /// O registro de partida: o editado, o copiado ou nenhum.
  late ProductSeed? _seed = _seedOf(widget.opened);

  /// A simulação de origem, na criação a partir dela.
  late Simulation? _source = widget.opened.simulation;

  final _name = TextEditingController();
  final _sku = TextEditingController();
  final _description = TextEditingController();
  final _notes = TextEditingController();
  final _unitCost = DecimalFieldController(decimals: 6, minDecimals: 2);
  final _units = DecimalFieldController(decimals: 0);
  final _price = DecimalFieldController(decimals: 2);
  TechnicalControllers? _technical;
  CategoryRef? _category;
  bool _isActive = true;
  ProductFees? _fees;
  final _focus = <String, FocusNode>{};

  ProductSeed? _seedOf(_Opened opened) {
    if (opened.simulation case final simulation?) {
      return productFromSimulation(simulation);
    }
    final product = opened.product;
    return product == null || widget.editing
        ? product
        : productFromCopy(product);
  }

  bool get _composed => _seed?.costing != null;

  /// O custo é digitado no cadastro e na cópia de um produto sem composição.
  bool get _editableCost => !widget.editing && !_composed;

  late final RecordFormCubit<ProductValues> _cubit;

  @override
  void initState() {
    super.initState();
    _fill(_seed);
    _cubit = RecordFormCubit(
      initial: _read(),
      // Na criação pela simulação, a versão conferida é a dela.
      target: widget.editing
          ? widget.opened.product!.info.target
          : _source?.info.target,
      validate: (values) =>
          validateProduct(values, withCost: _editableCost, composed: _composed),
      save: _save,
      reload: _reload,
      fieldErrors: (code) => code == AppErrorCode.duplicate
          ? const {'sku': 'Já existe um produto com este SKU.'}
          : null,
    );
  }

  @override
  void dispose() {
    _cubit.close();
    for (final controller in [_name, _sku, _description, _notes]) {
      controller.dispose();
    }
    _unitCost.dispose();
    _units.dispose();
    _price.dispose();
    _technical?.dispose();
    for (final node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  List<ProductFees> get _channels => [
    for (final channel in _sources.channels)
      if (channel.isConfigured && !channel.isArchived) feesOf(channel, null),
  ];

  void _fill(ProductSeed? seed) {
    _name.text = seed?.name ?? '';
    _sku.text = seed?.sku ?? '';
    _description.text = seed?.description ?? '';
    _notes.text = seed?.notes ?? '';
    _category = seed?.category;
    _isActive = seed?.isActive ?? true;
    _unitCost.decimal = seed?.unitCost;
    _price.decimal = seed?.salePrice;
    final units = seed?.fees.unitsPerOrder;
    _units.decimal = units == null ? null : Decimal('$units');
    if (seed != null) {
      _fees = seed.fees;
    } else {
      final standard = _sources.channels
          .where((item) => item.isDefault && item.isConfigured)
          .firstOrNull;
      _fees = standard == null ? null : feesOf(standard, null);
    }
    // Com composição, os técnicos não são editáveis.
    final data = seed?.costing == null ? seed?.technical : null;
    _technical?.dispose();
    _technical = data == null ? null : TechnicalControllers.from(data);
  }

  ProductValues _read() => (
    name: _name.text,
    sku: _sku.text,
    description: _description.text,
    notes: _notes.text,
    category: _category,
    isActive: _isActive,
    unitCost: _unitCost.parsed,
    fees: _fees,
    unitsPerOrder: _units.parsed,
    salePrice: _price.parsed,
    technical: _technical?.read,
  );

  void _changed([String? field]) {
    _cubit.change(_read(), field: field);
    setState(() {});
  }

  Future<String> _save(ProductValues values, RecordTarget? target) {
    if (_source != null) {
      return widget.deps.products.createFromSimulation(
        target!,
        detailsOf(values),
      );
    }
    final input = toProductInput(
      values,
      _sources,
      _seed,
      withCost: _editableCost,
      photoId: widget.editing ? _seed!.photoId : null,
    );
    return target == null
        ? widget.deps.products.create(input)
        : widget.deps.products.update(target, input);
  }

  Future<(ProductValues, RecordTarget)> _reload() async {
    final opened = await widget.load();
    _sources = opened.sources;
    _source = opened.simulation;
    _seed = _seedOf(opened);
    _fill(_seed);
    return (_read(), (_source?.info ?? opened.product!.info).target);
  }

  Future<void> _open(String path) async {
    await context.push<void>(path);
    if (!mounted) return;
    try {
      final opened = await widget.load();
      if (!mounted) return;
      setState(() => _sources = opened.sources);
    } on AppError {
      // O que está aberto continua; a lista velha é relida na próxima vez.
    }
  }

  /// Sai do formulário para o produto já criado; com alteração, pergunta.
  Future<void> _openOrigin(String id) async {
    if (_cubit.state.dirty) {
      final leave = await showCfConfirm(
        context,
        title: 'Sair sem salvar?',
        message: 'O que você digitou será perdido.',
        confirmLabel: 'Descartar e sair',
        cancelLabel: 'Continuar editando',
        kind: CfConfirmKind.discard,
      );
      if (!leave) return;
    }
    if (mounted) context.go(ProductRoutes.product(id));
  }

  FocusNode _node(String field) => _focus.putIfAbsent(field, FocusNode.new);

  Future<void> _pickCategory() async {
    final pick = await showCategorySheet(
      context,
      categories: _categories,
      selected: _category?.id,
    );
    if (pick == null || !mounted) return;
    switch (pick) {
      case PickedCategory(:final category):
        _category = category == null
            ? null
            : (id: category.id, name: category.name);
        _changed();
      case CreateCategory():
        final id = await showCategoryDialog(
          context,
          categories: widget.deps.categories,
        );
        if (id != null) await _readCategories(choose: id);
      case ManageCategories():
        await context.push<void>(ProductRoutes.categories);
        await _readCategories();
    }
  }

  /// Relê sem tocar no digitado. A escolhida segue o nome atual, ou sai se
  /// foi excluída.
  Future<void> _readCategories({String? choose}) async {
    final List<Category> categories;
    try {
      categories = await widget.deps.categories.list();
    } on AppError {
      return;
    }
    if (!mounted) return;
    _categories = categories;
    final wanted = choose ?? _category?.id;
    final found = categories.where((item) => item.id == wanted).firstOrNull;
    _category = found == null ? null : (id: found.id, name: found.name);
    _changed();
  }

  /// Voltar ao canal salvo traz as taxas salvas; outro, as atuais dele.
  Future<void> _pickChannel() async {
    final saved = _seed?.fees;
    final channels = _channels;
    final archived =
        saved != null &&
        !channels.any((item) => item.channelId == saved.channelId);
    final id = await showPickSheet(
      context,
      title: 'Canal de referência',
      selected: _fees?.channelId,
      options: [
        for (final item in channels)
          (id: item.channelId, title: item.channelName, subtitle: null),
        if (archived)
          (
            id: saved.channelId,
            title: '${saved.channelName} (arquivado)',
            subtitle: null,
          ),
      ],
    );
    if (id == null) return;
    final restored = saved != null && id == saved.channelId;
    _fees = restored
        ? saved
        : channels.firstWhere((item) => item.channelId == id);
    final units = restored ? saved.unitsPerOrder : null;
    _units.decimal = units == null ? null : Decimal('$units');
    _changed('channel');
  }

  /// Só sem dados técnicos: com eles, quem atualiza é o recálculo (RF-M010-10).
  ProductFees? _outdated() {
    final fees = _fees;
    if (fees == null || _seed == null || _seed!.technical != null) return null;
    final current = _sources.channels
        .where((item) => item.id == fees.channelId && item.isConfigured)
        .firstOrNull;
    return current == null || !feesChanged(fees, current)
        ? null
        : feesOf(current, null);
  }

  Widget _cost(BuildContext context, Map<String, String> errors) {
    if (_editableCost) {
      return DecimalField.money(
        label: 'Custo por peça',
        controller: _unitCost,
        focusNode: _node('unitCost'),
        error: errors['unitCost'],
        help:
            'Inclua a embalagem no custo ou informe-a em cada venda, nunca '
            'nos dois.',
        onChanged: (_) => _changed('unitCost'),
      );
    }
    final simulation = _seed!.simulation;
    return CfKeyValue(
      label: simulation == null
          ? 'Custo por peça'
          : 'Custo por peça, da simulação ${simulation.name}',
      value: formatMoney(_seed!.unitCost),
    );
  }

  List<Widget> _fields(
    BuildContext context,
    RecordFormState<ProductValues> state,
  ) {
    final errors = state.errors;
    final outdated = _outdated();
    Widget text(
      String field,
      String label,
      TextEditingController controller, {
      int maxLines = 1,
    }) => CfField(
      label: label,
      controller: controller,
      focusNode: _node(field),
      error: errors[field],
      maxLines: maxLines,
      textInputAction: maxLines == 1
          ? TextInputAction.next
          : TextInputAction.newline,
      onChanged: (_) => _changed(field),
    );

    return [
      text('name', 'Nome', _name),
      FieldPair(
        text('sku', 'SKU (opcional)', _sku),
        CfSelectField(
          label: 'Categoria',
          value: _category?.name,
          placeholder: 'Sem categoria',
          onTap: _pickCategory,
        ),
      ),
      if (_source case final source?) ...[
        CfNote(
          kind: CfNoteKind.info,
          message:
              'Custo, dados técnicos e canal vêm da simulação '
              '${source.snapshot.details.name} e não mudam aqui.',
        ),
        OriginWarning(
          deps: widget.deps,
          simulationId: source.info.id,
          onOpen: _openOrigin,
        ),
      ],
      _cost(context, errors),
      if (_source != null)
        CfKeyValue(label: 'Canal de referência', value: _fees!.channelName)
      else
        CfSelectField(
          label: 'Canal de referência',
          value: _fees?.channelName,
          error: errors['channel'],
          onTap: _pickChannel,
        ),
      if (_source == null && _fees?.fixedFeeBasis == .perOrder)
        DecimalField(
          label: 'Unidades por pedido',
          optional: true,
          controller: _units,
          focusNode: _node('units'),
          error: errors['units'],
          onChanged: (_) => _changed('units'),
        ),
      if (outdated != null)
        CfNote(
          kind: CfNoteKind.warning,
          message: 'As taxas do canal mudaram.',
          actionLabel: 'Atualizar taxas do canal',
          onAction: () {
            _fees = outdated;
            _changed('channel');
          },
        ),
      DecimalField.money(
        label: 'Preço de venda',
        controller: _price,
        focusNode: _node('salePrice'),
        error: errors['salePrice'],
        onChanged: (_) => _changed('salePrice'),
      ),
      Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final (value, label) in const [
            (true, 'Ativo'),
            (false, 'Inativo'),
          ])
            CfChip(
              label: label,
              selected: _isActive == value,
              onTap: () {
                _isActive = value;
                _changed();
              },
            ),
        ],
      ),
      text('description', 'Descrição (opcional)', _description, maxLines: 3),
      text('notes', 'Observações (opcional)', _notes, maxLines: 3),
      if (_source == null) ..._technicalSection(context, errors),
    ];
  }

  List<Widget> _technicalSection(
    BuildContext context,
    Map<String, String> errors,
  ) {
    final technical = _technical;
    return [
      Semantics(
        header: true,
        child: Text(
          'Dados técnicos',
          style: AppText.section.copyWith(color: context.colors.text),
        ),
      ),
      if (_composed)
        Text(
          'Para mudar os dados técnicos, informe um novo custo ou crie o '
          'produto de outra simulação.',
          style: AppText.support.copyWith(color: context.colors.textSecondary),
        )
      else if (technical == null)
        CfButton(
          label: 'Incluir dados técnicos',
          variant: CfButtonVariant.secondary,
          onPressed: () {
            final defaults = technicalDefaults(_sources);
            _technical = TechnicalControllers.blank(
              printerId: defaults.printerId,
              failureRate: defaults.failureRate,
            );
            _changed();
          },
        )
      else ...[
        TechnicalFields(
          technical: technical,
          sources: _sources,
          saved: _seed?.technical,
          errors: errors,
          focus: _node,
          changed: _changed,
          open: _open,
        ),
        CfButton(
          label: 'Remover dados técnicos',
          variant: CfButtonVariant.text,
          onPressed: () {
            technical.dispose();
            _technical = null;
            _changed();
          },
        ),
      ],
    ];
  }

  /// Mínimo, lucro e margem a cada tecla.
  Widget _summary(
    BuildContext context,
    RecordFormState<ProductValues> state, {
    required bool compact,
  }) {
    final fees = _fees;
    final cost = _editableCost ? _unitCost.decimal : _seed!.unitCost;
    final units = _units.decimal;
    final complete = fees == null || cost == null
        ? null
        : (
            channelId: fees.channelId,
            channelName: fees.channelName,
            commission: fees.commission,
            tax: fees.tax,
            fixedFee: fees.fixedFee,
            fixedFeeBasis: fees.fixedFeeBasis,
            unitsPerOrder: units == null
                ? null
                : int.tryParse(units.value.split('.').first),
          );
    final result = complete == null
        ? null
        : estimate(_price.decimal, cost!, complete);
    final value = result is PricingOk<PriceEvaluation, PricingField>
        ? result.value
        : null;
    final minimum = complete == null ? null : minimumPrice(cost!, complete);
    final c = context.colors;
    final loss =
        value != null && compareDecimals(value.profit, Decimal('0')) < 0;
    return CfSummaryBar(
      compact: compact,
      values: [
        CfSummaryValue(label: 'Mínimo', value: formatMoney(minimum)),
        CfSummaryValue(
          label: loss ? 'Prejuízo' : 'Lucro',
          value: formatMoney(value?.profit),
          emphasis: true,
          color: value == null
              ? null
              : loss
              ? c.loss
              : c.profit,
          icon: loss ? AppIcons.error : null,
        ),
        CfSummaryValue(label: 'Margem', value: formatPercent(value?.netMargin)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => RecordFormScaffold<ProductValues>(
    cubit: _cubit,
    forms: widget.deps.forms,
    texts: widget.editing
        ? (
            title: 'Editar produto',
            submit: 'Salvar alterações',
            saved: 'Alterações salvas.',
            failed: 'As alterações não foram salvas.',
            unknown: 'Não sabemos se as alterações foram salvas',
          )
        : (
            title: 'Novo produto',
            submit:
                _source?.snapshot.details.status == SimulationStatus.underReview
                ? 'Aprovar e salvar'
                : 'Salvar produto',
            saved: 'Produto salvo.',
            failed: 'O produto não foi salvo.',
            unknown: 'Não sabemos se o produto foi salvo',
          ),
    onReload: (_) => setState(() {}),
    conflict: _source == null
        ? null
        : (
            title: 'A simulação foi alterada',
            message: 'Recarregue para usar os valores atuais.',
          ),
    onSaved: (context, id) {
      if (_source != null) {
        // Sai da aba da simulação para a dos produtos.
        context.go(ProductRoutes.product(id));
      } else if (!widget.editing) {
        context.pushReplacement(ProductRoutes.product(id));
      } else if (context.canPop()) {
        context.pop();
      } else {
        context.go(ProductRoutes.product(id));
      }
    },
    onDeleted: (context) => context.go(ProductRoutes.list),
    onViewList: (context) => context.go(ProductRoutes.list),
    focusNodes: _focus,
    summary: _summary,
    fields: _fields,
  );
}
