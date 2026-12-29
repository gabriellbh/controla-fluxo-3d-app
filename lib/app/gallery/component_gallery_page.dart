import 'package:flutter/material.dart';

import '../../core/decimal.dart';
import '../../shared/components/components.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_icons.dart';

/// Galeria interna, só no ambiente de desenvolvimento (RF-M003-09).
/// Os valores são os do exemplo de referência das specs 007 e 011.
class ComponentGalleryPage extends StatefulWidget {
  const ComponentGalleryPage({super.key});

  @override
  State<ComponentGalleryPage> createState() => _ComponentGalleryPageState();
}

class _ComponentGalleryPageState extends State<ComponentGalleryPage> {
  final _weight = TextEditingController(text: '120');
  final _tariff = TextEditingController(text: '1,05');
  final _tax = TextEditingController(text: '86');
  final _search = TextEditingController();
  final _pieces = TextEditingController(text: '4');
  final _hours = TextEditingController(text: '5');
  final _minutes = TextEditingController(text: '30');
  bool _margin = true;
  bool _open = true;
  int _tab = 0;

  @override
  void dispose() {
    for (final controller in [
      _weight,
      _tariff,
      _tax,
      _search,
      _pieces,
      _hours,
      _minutes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _step(int delta) {
    final next = (int.tryParse(_pieces.text) ?? 1) + delta;
    if (next >= 1) _pieces.text = '$next';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Componentes')),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CfSummaryBar(
            onExpand: _openSheet,
            values: const [
              CfSummaryValue(label: 'Custo por peça', value: r'R$ 10,20'),
              CfSummaryValue(
                label: 'Preço sugerido',
                value: r'R$ 28,40',
                emphasis: true,
              ),
            ],
          ),
          CfNavBar(
            items: const [
              CfNavItem(icon: AppIcons.home, label: 'Início'),
              CfNavItem(icon: AppIcons.simulations, label: 'Simulações'),
              CfNavItem(icon: AppIcons.sales, label: 'Vendas'),
              CfNavItem(icon: AppIcons.products, label: 'Produtos'),
              CfNavItem(icon: AppIcons.more, label: 'Mais'),
            ],
            currentIndex: _tab,
            onSelected: (index) => setState(() => _tab = index),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          CfTabHeader(
            title: 'CfTabHeader',
            actions: [
              IconButton(
                onPressed: () {},
                tooltip: 'Adicionar',
                icon: const Icon(AppIcons.add),
              ),
            ],
          ),
          CfSection(
            title: 'Folhas e diálogos',
            child: Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final MapEntry(key: label, value: open) in {
                  'Folha': _openSheet,
                  'Diálogo': _openDialog,
                  'Ações': _openActions,
                  'Confirmar': _openConfirm,
                }.entries)
                  TextButton(onPressed: open, child: Text('Abrir: $label')),
              ],
            ),
          ),
          CfSection(
            title: 'CfHeroValue',
            child: CfHeroValue(
              label: 'Lucro',
              value: r'R$ 25,89',
              support: r'25,89% do recebido de R$ 100,00',
              color: c.profit,
            ),
          ),
          CfSection(
            title: 'CfButton',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                CfButton(label: 'Salvar', onPressed: _openDialog),
                CfButton(
                  label: 'Cancelar',
                  variant: CfButtonVariant.secondary,
                  onPressed: _openDialog,
                ),
                CfButton(
                  label: 'Descartar',
                  variant: CfButtonVariant.danger,
                  onPressed: _openDialog,
                ),
                CfButton(
                  label: 'Continuar editando',
                  variant: CfButtonVariant.text,
                  onPressed: _openDialog,
                ),
                const CfButton(label: 'Desabilitado', onPressed: null),
                CfButton(
                  label: 'Salvando',
                  loading: true,
                  onPressed: _openDialog,
                ),
              ],
            ),
          ),
          CfSection(
            title: 'CfField',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [
                CfField(
                  label: 'Peso usado',
                  controller: _weight,
                  unit: 'g',
                  decimal: true,
                ),
                CfField(
                  label: 'Tarifa de energia',
                  controller: _tariff,
                  prefix: r'R$',
                  unit: '/kWh',
                  decimal: true,
                  suggested: '0,95',
                  onReset: () => _tariff.text = '0,95',
                ),
                CfField(
                  label: 'Imposto',
                  controller: _tax,
                  unit: '%',
                  decimal: true,
                  error: 'A soma precisa ficar abaixo de 100%.',
                ),
                CfSelectField(
                  label: 'Impressora',
                  value: 'Bambu Lab A1 Mini',
                  onTap: _openSheet,
                ),
                CfSearchField(
                  hint: 'Buscar por nome ou SKU',
                  controller: _search,
                  onChanged: (_) {},
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: CfStepper(
                    semanticLabel: 'peças',
                    controller: _pieces,
                    onChanged: (_) {},
                    onDecrement: () => _step(-1),
                    onIncrement: () => _step(1),
                  ),
                ),
              ],
            ),
          ),
          CfSection(
            title: 'CfDateField e CfDurationField',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [
                CfDateField(
                  label: 'Data da venda',
                  value: '23/12/2026',
                  onPick: () {},
                  onClear: () {},
                ),
                CfDateField(
                  label: 'Entrega (opcional)',
                  value: null,
                  onPick: () {},
                  error: 'Informe uma data a partir de hoje.',
                ),
                CfDurationField(
                  label: 'Tempo de impressão',
                  hours: _hours,
                  minutes: _minutes,
                ),
              ],
            ),
          ),
          const CfSection(
            title: 'CfCompareTable',
            child: SizedBox(
              height: 320,
              child: CfCompareTable(
                lastLabel: 'Ver a coluna PETG',
                header: [
                  (semantics: 'PLA', child: Text('PLA')),
                  (semantics: 'PETG', child: Text('PETG')),
                ],
                rows: [
                  (
                    label: 'Custo por peça',
                    cells: [
                      (semantics: 'PLA, 10,20', child: Text('R\$ 10,20')),
                      (semantics: 'PETG, 10,85', child: Text('R\$ 10,85')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const CfSection(
            title: 'CfFieldError',
            child: CfFieldError('Use vírgula para as casas decimais.'),
          ),
          CfSection(
            title: 'CfFilterButton',
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                CfFilterButton(count: 0, onTap: () {}),
                CfFilterButton(count: 3, onTap: () {}),
              ],
            ),
          ),
          CfSection(
            title: 'CfEmptyState',
            child: CfEmptyState(
              icon: AppIcons.products,
              title: 'Nenhum produto',
              message: 'Cadastre o primeiro produto para começar.',
              actions: [CfButton(label: 'Novo produto', onPressed: () {})],
            ),
          ),
          const CfSection(
            title: 'CfPairWrap',
            child: CfPairWrap(
              start: Text('Faturamento do mês'),
              end: Text(r'R$ 4.812,60'),
            ),
          ),
          CfSection(
            title: 'CfFooterActions',
            child: CfFooterActions(
              children: [
                CfButton(
                  label: 'Salvar em análise',
                  variant: CfButtonVariant.secondary,
                  onPressed: () {},
                ),
                CfButton(label: 'Salvar aprovada', onPressed: () {}),
              ],
            ),
          ),
          CfSection(
            title: 'CfStatus',
            child: Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.sm,
              children: [
                for (final kind in CfStatusKind.values) CfStatus(kind),
              ],
            ),
          ),
          CfSection(
            title: 'CfPercentBar e CfOptionCard',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                CfPercentBar(
                  label: 'Soma dos três',
                  value: '50,00%',
                  percent: Decimal('50'),
                  help: 'Precisa ficar abaixo de 100%.',
                ),
                CfOptionCard(
                  title: 'Por unidade',
                  description: '3 peças pagam 3 taxas.',
                  selected: false,
                  onTap: () {},
                ),
                CfOptionCard(
                  title: 'Por pedido',
                  description: '3 peças no mesmo pedido pagam 1 taxa.',
                  selected: true,
                  onTap: () {},
                ),
              ],
            ),
          ),
          CfSection(
            title: 'CfChip e CfSegmented',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    CfChip(
                      label: 'Filtros: 2',
                      icon: AppIcons.filters,
                      selected: true,
                      onTap: () {},
                    ),
                    CfChip(label: 'Shopee', selected: true, onTap: () {}),
                    CfChip(label: 'Mercado Livre', onTap: () {}),
                  ],
                ),
                CfSegmented<bool>(
                  options: const {true: 'Margem', false: 'Markup'},
                  value: _margin,
                  onChanged: (value) => setState(() => _margin = value),
                ),
              ],
            ),
          ),
          const CfSection(
            title: 'CfNote',
            child: Column(
              spacing: AppSpacing.sm,
              children: [
                CfNote(
                  kind: CfNoteKind.info,
                  message: 'Último backup há 9 dias.',
                ),
                CfNote(
                  kind: CfNoteKind.error,
                  title: 'O rolo não foi salvo.',
                  message: 'O que você digitou continua aqui.',
                ),
                CfNote(
                  kind: CfNoteKind.offline,
                  title: 'Sem conexão.',
                  message: 'Os dados podem estar desatualizados.',
                ),
              ],
            ),
          ),
          const CfSection(
            title: 'CfPriceRuler',
            child: CfPriceRuler(
              cost: r'R$ 10,20',
              minimum: r'R$ 17,76',
              price: r'R$ 28,40',
              costFraction: 0.3592,
              minimumFraction: 0.6254,
              testedFraction: 0.5986,
            ),
          ),
          const CfSection(
            title: 'CfProfitLedger',
            child: CfProfitLedger(entries: _ledger),
          ),
          const CfSection(
            title: 'CfCostBars',
            child: CfCostBars(
              items: [
                CfCostBar(
                  label: 'Mão de obra',
                  value: r'R$ 15,00',
                  share: '36,76%',
                  fraction: 0.7352,
                ),
                CfCostBar(
                  label: 'Filamento',
                  value: r'R$ 13,20',
                  share: '32,35%',
                  fraction: 0.647,
                ),
              ],
            ),
          ),
          CfSection(
            title: 'CfListRow e CfKeyValue',
            child: Column(
              children: [
                CfListRow(
                  title: 'Suporte de fone e mais 1',
                  value: r'R$ 100,00',
                  subtitle: 'nº 1042 · Hoje · Shopee',
                  status: const CfStatus(CfStatusKind.completed),
                  onTap: () {},
                ),
                CfListRow(
                  title: 'Chaveiro',
                  value: r'R$ 20,00',
                  subtitle: 'nº 1040 · 21/12/2026 · Venda direta',
                  status: const CfStatus(CfStatusKind.cancelled),
                  cancelled: true,
                  onTap: () {},
                ),
                CfKeyValue(
                  label: 'Lucro por peça',
                  value: r'R$ 8,52',
                  strong: true,
                  valueColor: c.profit,
                ),
                const CfKeyValue(label: 'Vida útil', value: null),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          CfAccordionSection(
            title: 'Impressão',
            summary: 'PLA preto, 120 g · 5 h 30 min · 4 peças',
            open: _open,
            onToggle: () => setState(() => _open = !_open),
            child: const CfSkeleton(widthFactor: 0.6),
          ),
        ],
      ),
    );
  }

  void _openActions() => showCfActionSheet<String>(
    context,
    title: 'Impressora',
    actions: const [
      CfAction(value: 'edit', label: 'Editar', icon: AppIcons.adjusted),
      CfAction(
        value: 'delete',
        label: 'Excluir',
        icon: AppIcons.cancelled,
        danger: true,
      ),
    ],
  );

  void _openConfirm() => showCfConfirm(
    context,
    title: 'Sair sem salvar?',
    message: 'O que você digitou será perdido.',
    confirmLabel: 'Descartar e sair',
    cancelLabel: 'Continuar editando',
    kind: CfConfirmKind.discard,
  );

  void _openSheet() => showCfSheet<void>(
    context,
    title: 'Resultado',
    builder: (_) => const CfHeroValue(
      label: 'Preço sugerido',
      value: r'R$ 28,40',
      support: 'Já inclui comissão, imposto e taxa fixa do canal',
    ),
  );

  void _openDialog() => showCfDialog<void>(
    context,
    title: r'Esta venda dá prejuízo de R$ 3,20',
    content: const Text(
      'Você recebe menos do que as taxas, os custos e o frete somados.',
    ),
    actions: (dialogContext) => [
      CfButton(
        label: 'Voltar e ajustar',
        onPressed: () => Navigator.of(dialogContext).pop(),
      ),
      CfButton(
        label: 'Registrar mesmo assim',
        variant: CfButtonVariant.danger,
        onPressed: () => Navigator.of(dialogContext).pop(),
      ),
    ],
  );
}

// Posições sobre o bruto de R$ 105,20.
const _ledger = [
  CfLedgerEntry(
    label: 'Bruto',
    value: r'R$ 105,20',
    kind: CfLedgerKind.total,
    start: 0,
    end: 1,
  ),
  CfLedgerEntry(
    label: 'Desconto',
    value: r'−R$ 5,20',
    kind: CfLedgerKind.deduction,
    start: 0.9506,
    end: 1,
  ),
  CfLedgerEntry(
    label: 'Recebido',
    value: r'R$ 100,00',
    kind: CfLedgerKind.total,
    start: 0,
    end: 0.9506,
  ),
  CfLedgerEntry(
    label: 'Comissão',
    note: '14%',
    value: r'−R$ 14,00',
    kind: CfLedgerKind.deduction,
    start: 0.8175,
    end: 0.9506,
  ),
  CfLedgerEntry(
    label: 'Imposto',
    note: '6%',
    value: r'−R$ 6,00',
    kind: CfLedgerKind.deduction,
    start: 0.7605,
    end: 0.8175,
  ),
  CfLedgerEntry(
    label: 'Taxa fixa',
    note: r'1 pedido × R$ 4,00',
    value: r'−R$ 4,00',
    kind: CfLedgerKind.deduction,
    start: 0.7224,
    end: 0.7605,
  ),
  CfLedgerEntry(
    label: 'Custo dos produtos',
    value: r'−R$ 38,11',
    kind: CfLedgerKind.deduction,
    start: 0.3602,
    end: 0.7224,
  ),
  CfLedgerEntry(
    label: 'Embalagem extra',
    value: r'−R$ 2,00',
    kind: CfLedgerKind.deduction,
    start: 0.3412,
    end: 0.3602,
  ),
  CfLedgerEntry(
    label: 'Frete',
    value: r'−R$ 10,00',
    kind: CfLedgerKind.deduction,
    start: 0.2461,
    end: 0.3412,
  ),
  CfLedgerEntry(
    label: 'Lucro',
    value: r'R$ 25,89',
    kind: CfLedgerKind.profit,
    start: 0,
    end: 0.2461,
  ),
];
