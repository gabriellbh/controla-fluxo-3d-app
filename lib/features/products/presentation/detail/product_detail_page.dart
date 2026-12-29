import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/forms/in_use_dialog.dart';
import '../../../../shared/forms/record_detail_scaffold.dart';
import '../../../pricing/domain/pricing.dart';
import '../../../simulations/presentation/result/result_blocks.dart';
import '../../../simulations/presentation/simulations_area.dart';
import '../../domain/estimate.dart';
import '../../domain/product.dart';
import '../photo/product_thumbnail.dart';
import '../products_area.dart';
import 'cost_history.dart';
import 'product_detail_cubit.dart';
import 'product_sections.dart';

enum _Action { recalculate, cost, duplicate, toggle, remove }

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({required this.deps, required this.id, super.key});

  final ProductsDeps deps;
  final String id;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late final _cubit = ProductDetailCubit(
    id: widget.id,
    products: widget.deps.products,
    changes: widget.deps.changes,
  )..refresh();

  /// Fica na tela até a próxima ação (RN-M003-04).
  String? _error;

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _toast(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  void _leave(String message) {
    _toast(message);
    context.go(ProductRoutes.list);
  }

  /// Falha que não é a exclusão recusada.
  Future<void> _failed(AppErrorCode code) async {
    if (code == AppErrorCode.notFound) {
      return _leave('Este registro foi excluído.');
    }
    setState(
      () => _error = code == AppErrorCode.conflict
          ? 'Este produto mudou enquanto você o via.'
          : code.message,
    );
    if (code == AppErrorCode.conflict || code == AppErrorCode.unknownResult) {
      await _cubit.refresh();
    }
  }

  Future<void> _setActive(Product product, {required bool isActive}) async {
    setState(() => _error = null);
    final result = await _cubit.setActive(product, isActive: isActive);
    if (result == null || !mounted) return;
    final error = result.error;
    if (error != null) return _failed(error);
    _toast(isActive ? 'Produto ativado.' : 'Produto inativado.');
  }

  Future<void> _remove(Product product) async {
    final confirmed = await showCfConfirm(
      context,
      title: 'Excluir o produto ${product.name}?',
      message:
          'A foto e o histórico de custos também serão excluídos. Isso não '
          'pode ser desfeito.',
      confirmLabel: 'Excluir produto',
      cancelLabel: 'Manter',
      kind: CfConfirmKind.destructive,
    );
    if (!confirmed || !mounted) return;
    setState(() => _error = null);
    final result = await _cubit.remove(product);
    if (result == null || !mounted) return;
    switch (result.error) {
      case null:
        // Depois do registro, como no web: se falhar, sobra um arquivo.
        if (product.photoId case final photo?) {
          unawaited(widget.deps.photos.delete(photo));
        }
        _leave('Produto excluído.');
      case AppErrorCode.inUse:
        final inactivate = await showInUseDialog(
          context,
          title: '${product.name} não pode ser excluído',
          message: product.isActive
              ? 'Ele aparece em vendas registradas. Você pode inativá-lo: ele '
                    'sai das novas vendas e o histórico continua.'
              : 'Ele aparece em vendas registradas, e já está inativo.',
          archiveLabel: product.isActive ? 'Inativar produto' : null,
        );
        if (inactivate && mounted) {
          await _setActive(product, isActive: false);
        }
      case final code:
        await _failed(code);
    }
  }

  Future<void> _actions() async {
    final product = _cubit.state.record;
    if (product == null) return;
    final action = await showCfActionSheet<_Action>(
      context,
      title: product.name,
      actions: [
        if (product.technical != null)
          const CfAction(
            value: _Action.recalculate,
            label: 'Recalcular custo',
            icon: AppIcons.update,
          ),
        const CfAction(
          value: _Action.cost,
          label: 'Informar custo',
          icon: AppIcons.adjusted,
        ),
        const CfAction(
          value: _Action.duplicate,
          label: 'Duplicar',
          icon: AppIcons.duplicate,
        ),
        CfAction(
          value: _Action.toggle,
          label: product.isActive ? 'Inativar' : 'Ativar',
          icon: product.isActive ? AppIcons.inactive : AppIcons.done,
        ),
        const CfAction(
          value: _Action.remove,
          label: 'Excluir',
          icon: AppIcons.delete,
          danger: true,
        ),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _Action.recalculate:
        await context.push(ProductRoutes.recalculate(product.info.id));
      case _Action.cost:
        await context.push(ProductRoutes.cost(product.info.id));
      case _Action.duplicate:
        await context.push(ProductRoutes.copy(product.info.id));
      case _Action.toggle:
        await _setActive(product, isActive: !product.isActive);
      case _Action.remove:
        await _remove(product);
    }
  }

  /// Foto ao lado do preço; com a fonte ampliada, em cima.
  Widget _top(BuildContext context, Product product) {
    final secondary = AppText.support.copyWith(
      color: context.colors.textSecondary,
    );
    final photo = ProductThumbnail(
      photos: widget.deps.photos,
      photoId: product.photoId,
      large: true,
    );
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        CfHeroValue(label: 'Preço', value: formatMoney(product.salePrice)),
        if ([product.sku, product.category?.name].nonNulls.join(' · ')
            case final line when line.isNotEmpty)
          Text(line, style: secondary),
        CfStatus(
          product.isActive ? CfStatusKind.active : CfStatusKind.inactive,
        ),
      ],
    );
    return isLargeText(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [photo, info],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.lg,
            children: [
              photo,
              Expanded(child: info),
            ],
          );
  }

  /// Custo, mínimo e preço na mesma régua, e quanto dá para descontar.
  List<Widget> _discount(BuildContext context, Product product) {
    final minimum = minimumPrice(product.unitCost, product.fees);
    if (minimum == null) return const [];
    final room = subtractDecimals(product.salePrice, minimum);
    final sign = compareDecimals(room, Decimal('0'));
    return [
      CfPriceRuler(
        cost: formatMoney(product.unitCost),
        minimum: formatMoney(minimum),
        price: formatMoney(product.salePrice),
        costFraction: cfFraction(product.unitCost, product.salePrice),
        minimumFraction: cfFraction(minimum, product.salePrice),
      ),
      const SizedBox(height: AppSpacing.sm),
      if (sign > 0)
        Text(
          'Dá para descontar até ${formatMoney(room)} sem prejuízo',
          style: AppText.bodyStrong.copyWith(color: context.colors.text),
        )
      else if (sign < 0)
        const CfNote(
          kind: CfNoteKind.error,
          message: 'O preço está abaixo do mínimo: há prejuízo.',
        ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        'Preço mínimo em ${product.fees.channelName}, com as taxas atuais do '
        'produto.',
        style: AppText.support.copyWith(color: context.colors.textSecondary),
      ),
    ];
  }

  String _authorship(Product product) {
    final info = product.info;
    String line(String verb, String? who, String at) =>
        '$verb ${who == null ? '' : 'por $who '}em ${formatDate(at)}';
    return [
      line('Criado', info.createdBy, info.createdAt),
      if (info.version > 1) line('Atualizado', info.updatedBy, info.updatedAt),
    ].join('\n');
  }

  List<Widget> _content(BuildContext context, Product product) {
    final value = switch (estimate(
      product.salePrice,
      product.unitCost,
      product.fees,
    )) {
      PricingOk(:final value) => value,
      PricingFailed() => null,
    };
    final c = context.colors;
    const gap = SizedBox(height: AppSpacing.lg);
    Widget text(String content) =>
        Text(content, style: AppText.body.copyWith(color: c.text));
    final technical = product.technical;
    final costing = product.costing;

    return [
      if (_error case final error?) ...[
        CfNote(kind: CfNoteKind.error, message: error),
        gap,
      ],
      _top(context, product),
      gap,
      ..._discount(context, product),
      gap,
      CfButton(
        label: 'Editar',
        icon: AppIcons.adjusted,
        variant: CfButtonVariant.secondary,
        onPressed: () => context.push(ProductRoutes.edit(product.info.id)),
      ),
      gap,
      CfKeyValue(label: 'Custo', value: formatMoney(product.unitCost)),
      CfKeyValue(
        label: 'Lucro estimado',
        value: formatMoney(value?.profit),
        strong: true,
        valueColor: value == null
            ? null
            : value.isLoss
            ? c.loss
            : c.profit,
      ),
      CfKeyValue(
        label: 'Margem estimada',
        value: formatPercent(value?.netMargin),
        showDivider: false,
      ),
      if (costing != null)
        productSection(context, 'Composição do custo', [
          CostComposition(cost: costing.cost),
          ...compositionValues(product),
        ]),
      if (technical != null)
        productSection(context, 'Dados técnicos', technicalValues(technical)),
      productSection(context, 'Canal e taxas', feeValues(product.fees)),
      productSection(context, 'Histórico de custos', [
        CostHistory(
          key: ValueKey(product.info.version),
          products: widget.deps.products,
          productId: product.info.id,
        ),
      ]),
      if (product.simulation case final simulation?)
        productSection(context, 'Simulação de origem', [
          Align(
            alignment: Alignment.centerLeft,
            child: CfButton(
              label: simulation.name,
              variant: CfButtonVariant.text,
              onPressed: () =>
                  context.push(SimulationRoutes.simulation(simulation.id)),
            ),
          ),
        ]),
      if (product.description case final description?)
        productSection(context, 'Descrição', [text(description)]),
      if (product.notes case final notes?)
        productSection(context, 'Observações', [text(notes)]),
      gap,
      Text(
        _authorship(product),
        style: AppText.support.copyWith(color: c.textSecondary),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => RecordDetailScaffold<Product>(
    cubit: _cubit,
    title: 'Produto',
    titleOf: (product) => product.name,
    errorTitle: 'Não foi possível carregar o produto',
    missingTitle: 'Este produto não existe mais',
    backLabel: 'Ver os produtos',
    onBack: () => context.go(ProductRoutes.list),
    actions: [
      IconButton(
        onPressed: _actions,
        tooltip: 'Ações do produto',
        icon: const Icon(AppIcons.actions),
      ),
    ],
    builder: _content,
  );
}
