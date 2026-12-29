import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../core/decimal.dart';
import '../../../../core/decimal_math.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../materials/domain/material_type.dart';
import '../../../materials/domain/roll.dart';
import '../../../materials/domain/roll_rules.dart';
import '../../domain/simulation.dart';

/// `rollId` nulo é o custo padrão do tipo.
typedef MaterialChoice = ({String materialTypeId, String? rollId});

/// A escolha, ou o pedido de cadastrar um rolo ([choice] nulo).
typedef MaterialPick = ({MaterialChoice? choice});

/// Primeiro o tipo, depois um rolo ou o custo padrão (RF-M008-03).
Future<MaterialPick?> showMaterialSheet(
  BuildContext context, {
  required List<MaterialTypeSummary> types,
  required List<RollOption> rolls,
  MaterialChoice? selected,
  LineRoll? archived,
  Decimal? archivedCost,
}) => showCfSheet<MaterialPick>(
  context,
  title: 'Escolher material',
  builder: (context) => _Materials(
    types: types,
    rolls: rolls,
    selected: selected,
    archived: archived,
    archivedCost: archivedCost,
  ),
);

/// Custo por grama a partir do custo por kg.
Decimal? _perGram(Decimal? perKg) =>
    perKg == null ? null : divideDecimals(perKg, Decimal('1000'), scale: 40);

class _Materials extends StatefulWidget {
  const _Materials({
    required this.types,
    required this.rolls,
    required this.selected,
    required this.archived,
    required this.archivedCost,
  });

  final List<MaterialTypeSummary> types;
  final List<RollOption> rolls;
  final MaterialChoice? selected;
  final LineRoll? archived;
  final Decimal? archivedCost;

  @override
  State<_Materials> createState() => _MaterialsState();
}

class _MaterialsState extends State<_Materials> {
  final _search = TextEditingController();
  late String? _type =
      widget.selected?.materialTypeId ?? widget.types.firstOrNull?.id;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Todas as palavras da busca no tipo, na marca ou na cor.
  bool _matches(Iterable<String?> parts) {
    final text = parts.nonNulls.join(' ').toLowerCase();
    return _search.text
        .toLowerCase()
        .split(' ')
        .every((word) => text.contains(word));
  }

  Widget _option({
    required String title,
    required String subtitle,
    required Decimal? perGram,
    required MaterialChoice choice,
  }) {
    final value = formatCostPerGram(perGram);
    return CfListRow(
      title: title,
      subtitle: subtitle,
      value: value,
      valueSemantics: spokenText(value),
      status: choice == widget.selected
          ? const CfStatus(CfStatusKind.ready, label: 'Escolhido')
          : null,
      onTap: () => Navigator.of(context).pop((choice: choice)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final searching = _search.text.trim().isNotEmpty;
    final shown = [
      for (final type in widget.types)
        if (searching || type.id == _type) type,
    ];
    final options = [
      for (final type in shown) ...[
        if (widget.archived case final roll?
            when roll.materialTypeId == type.id &&
                _matches([type.name, roll.label]))
          _option(
            title: '${roll.label} (arquivado)',
            subtitle: 'Valor salvo nesta simulação',
            perGram: _perGram(widget.archivedCost),
            choice: (materialTypeId: type.id, rollId: roll.id),
          ),
        for (final roll in widget.rolls)
          if (roll.materialTypeId == type.id &&
              _matches([type.name, roll.brand, roll.color]))
            _option(
              title: rollTitle(materialName: type.name, color: roll.color),
              subtitle: [
                'Rolo${roll.brand == null ? '' : ' ${roll.brand}'}',
                formatWeight(roll.cost.netWeight),
              ].join(', '),
              perGram: rollCostPerGram(roll.cost),
              choice: (materialTypeId: type.id, rollId: roll.id),
            ),
        if (_matches([type.name, 'custo padrão']))
          _option(
            title: 'Custo padrão de ${type.name}',
            subtitle: 'Sem escolher um rolo',
            perGram: _perGram(type.defaultCostPerKg),
            choice: (materialTypeId: type.id, rollId: null),
          ),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        CfSearchField(
          hint: 'Buscar tipo, marca ou cor',
          controller: _search,
          onChanged: (_) => setState(() {}),
        ),
        if (!searching)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final type in widget.types)
                CfChip(
                  label: type.name,
                  selected: type.id == _type,
                  onTap: () => setState(() => _type = type.id),
                ),
            ],
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: options.isEmpty
              ? [const Text('Nenhum material encontrado.')]
              : options,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: CfButton(
            label: 'Cadastrar novo rolo',
            icon: AppIcons.add,
            variant: CfButtonVariant.text,
            onPressed: () => Navigator.of(context).pop((choice: null)),
          ),
        ),
      ],
    );
  }
}
