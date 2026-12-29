/// As cinco seções do formulário (RF-M008-01).
library;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../channels/domain/channel.dart';
import '../../../channels/presentation/channel_routes.dart';
import '../../../materials/domain/roll_rules.dart';
import '../../../materials/presentation/materials_area.dart';
import '../../../pricing/domain/pricing.dart';
import '../../../printers/domain/printer_rules.dart';
import '../../../printers/presentation/printers_area.dart';
import '../../../settings/domain/settings_rules.dart';
import '../../../settings/presentation/settings_area.dart';
import '../../domain/simulation.dart';
import '../simulation_status.dart';
import 'adjustable_field.dart';
import 'form_view.dart';
import 'material_sheet.dart';
import 'pick_sheet.dart';
import 'simulation_values.dart';

const _bases = {
  FixedFeeBasis.perUnit: 'Por unidade',
  FixedFeeBasis.perOrder: 'Por pedido',
};

Widget _column(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  spacing: AppSpacing.lg,
  children: children,
);

Widget _plainText(
  FormView view,
  String field,
  String label,
  SimulationValues Function(String text) apply, {
  int maxLength = 2000,
  int maxLines = 1,
}) => CfField(
  label: label,
  controller: view.text(field),
  focusNode: view.focusOf(field),
  error: view.errorFor(field),
  maxLength: maxLength,
  maxLines: maxLines,
  onChanged: (text) => view.typed(field, text, apply(text)),
);

Widget _duration(
  FormView view,
  String field,
  String label,
  SimulationValues Function(DurationValues value) apply,
) {
  void changed() {
    final hours = view.text('$field.hours').text;
    final minutes = view.text('$field.minutes').text;
    view.cubit.change(apply((hours: hours, minutes: minutes)), field: field);
  }

  return CfDurationField(
    label: label,
    hours: view.text('$field.hours'),
    minutes: view.text('$field.minutes'),
    hoursFocus: view.focusOf(field),
    error: view.errorFor(field),
    onChanged: changed,
  );
}

/// Como "PLA preto · Nortefil".
String? materialLabel(FormView view, MaterialValues line) {
  final sources = view.state.sources;
  final type = sources.materialTypes
      .where((item) => item.id == line.materialTypeId)
      .firstOrNull;
  if (type == null) return null;
  final roll = sources.rolls
      .where((item) => item.id == line.rollId)
      .firstOrNull;
  if (roll == null) {
    final archived = sources is EffectiveSources
        ? sources.lineRolls.nonNulls
              .where((item) => item.id == line.rollId)
              .firstOrNull
        : null;
    return archived == null ? type.name : '${archived.label} (arquivado)';
  }
  return [
    rollTitle(materialName: type.name, color: roll.color),
    ?roll.brand,
  ].join(' · ');
}

// Peça

String pieceSummary(FormView view) {
  final name = view.values.name.trim();
  return name.isEmpty ? 'Sem nome' : name;
}

Widget pieceSection(FormView view) => _column([
  _plainText(
    view,
    'name',
    'Nome da peça',
    (text) => view.values.copyWith(name: text),
    maxLength: 150,
  ),
  _plainText(
    view,
    'description',
    'Descrição (opcional)',
    (text) => view.values.copyWith(description: text),
    maxLines: 3,
  ),
  _plainText(
    view,
    'notes',
    'Observações (opcional)',
    (text) => view.values.copyWith(notes: text),
    maxLines: 3,
  ),
]);

// Impressão

String printSummary(FormView view) {
  final calculation = view.state.calculation;
  final lines = view.values.materials;
  final first = materialLabel(view, lines.first);
  return [
    [
      if (lines.length > 1) '${lines.length} materiais' else ?first,
      if (calculation.totalWeight case final weight?) formatWeight(weight),
    ].join(', '),
    if (calculation.batch.printMinutes case final minutes?)
      formatDuration(minutes),
    if (calculation.batch.pieces case final pieces?) piecesLabel(pieces),
  ].where((part) => part.isNotEmpty).join(' · ');
}

Widget _material(BuildContext context, FormView view, int index) {
  final line = view.values.materials[index];
  final lines = view.values.materials;
  final cost = view.state.calculation.materials[index];
  final many = lines.length > 1;
  final number = many ? ' ${index + 1}' : '';
  final perKg = cost.costPerKg;
  final perGram = perKg == null
      ? null
      : '${line.rollId == null ? 'Custo padrão' : 'Rolo'} · '
            '${formatCostPerGram(cost.costPerGram)}';

  SimulationValues replace(MaterialValues next) => view.values.copyWith(
    materials: [
      for (final (i, item) in lines.indexed) i == index ? next : item,
    ],
  );

  Future<void> choose() async {
    final pick = await showMaterialSheet(
      context,
      types: view.state.sources.materialTypes,
      rolls: view.state.sources.rolls,
      // O rolo arquivado só é oferecido à linha que o salvou.
      archived: view.state.sources is EffectiveSources
          ? (view.state.sources as EffectiveSources).lineRolls[index]
          : null,
      archivedCost: line.savedLine == null
          ? null
          : view.values.saved?.lines[line.savedLine!].costPerKg,
      selected: line.materialTypeId == null
          ? null
          : (materialTypeId: line.materialTypeId!, rollId: line.rollId),
    );
    if (pick == null || view.cubit.isClosed) return;
    final choice = pick.choice;
    if (choice == null) return view.open(MaterialRoutes.newRoll);
    view.cubit.change(
      replace((
        savedLine: view.values.materials[index].savedLine,
        materialTypeId: choice.materialTypeId,
        rollId: choice.rollId,
        weight: view.values.materials[index].weight,
      )),
    );
  }

  return Column(
    key: view.anchor('materials.$index.type'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.lg,
    children: [
      CfSelectField(
        label: 'Material$number',
        value: materialLabel(view, line),
        help: perGram,
        error:
            view.errorFor('materials.$index.type') ??
            view.errorFor('materials.$index.roll'),
        onTap: choose,
      ),
      DecimalField.weight(
        label: 'Peso usado$number',
        controller: view.number('materials.$index.weight'),
        focusNode: view.focusOf('materials.$index.weight'),
        error: view.errorFor('materials.$index.weight'),
        onChanged: (text) => view.typed(
          'materials.$index.weight',
          text,
          replace((
            savedLine: line.savedLine,
            materialTypeId: line.materialTypeId,
            rollId: line.rollId,
            weight: text,
          )),
        ),
      ),
      if (many)
        Align(
          alignment: Alignment.centerLeft,
          child: CfButton(
            label: 'Remover material ${index + 1}',
            variant: CfButtonVariant.text,
            onPressed: () => view.cubit.change(
              view.values.copyWith(
                materials: [
                  for (final (i, item) in lines.indexed)
                    if (i != index) item,
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

Widget printSection(BuildContext context, FormView view) {
  final values = view.values;
  final pieces = int.tryParse(values.pieces);
  final printers = view.state.sources.printers;
  final total = view.state.calculation.totalWeight;

  void setPieces(String text) =>
      view.typed('pieces', text, view.values.copyWith(pieces: text));
  void step(int delta) {
    final next = '${(pieces ?? 0) + delta}';
    view.cubit.change(view.values.copyWith(pieces: next), field: 'pieces');
  }

  Future<void> choosePrinter() async {
    final id = await showPickSheet(
      context,
      title: 'Impressora',
      selected: values.printerId,
      options: [
        for (final printer in printers)
          (
            id: printer.id,
            title:
                view.state.registry.printers.any(
                  (item) => item.id == printer.id,
                )
                ? printer.name
                : '${printer.name} (arquivada)',
            subtitle: printer.isDefault ? 'Padrão' : null,
          ),
      ],
    );
    if (id == null || view.cubit.isClosed) return;
    view.cubit.change(view.values.copyWith(printerId: id));
  }

  return _column([
    for (var i = 0; i < values.materials.length; i++)
      _material(context, view, i),
    Align(
      alignment: Alignment.centerLeft,
      child: CfButton(
        label: 'Adicionar outro material',
        icon: AppIcons.add,
        variant: CfButtonVariant.text,
        onPressed: () => view.cubit.change(
          view.values.copyWith(
            materials: [...view.values.materials, emptyMaterial],
          ),
        ),
      ),
    ),
    if (values.materials.length > 1)
      CfKeyValue(label: 'Peso total', value: formatWeight(total)),
    _duration(
      view,
      'printTime',
      'Tempo de impressão do lote',
      (value) => view.values.copyWith(printTime: value),
    ),
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        CfPairWrap(
          start: Text(
            'Peças no lote',
            style: AppText.label.copyWith(color: context.colors.text),
          ),
          end: CfStepper(
            semanticLabel: 'Peças no lote',
            controller: view.text('pieces'),
            onChanged: setPieces,
            onDecrement: (pieces ?? 0) > 1 ? () => step(-1) : null,
            onIncrement: (pieces ?? 0) < 999999 ? () => step(1) : null,
          ),
        ),
        if (view.errorFor('pieces') case final error?) CfFieldError(error),
      ],
    ),
    KeyedSubtree(
      key: view.anchor('printerId'),
      child: CfSelectField(
        label: 'Impressora',
        value: view.state.calculation.printer?.name,
        error: view.errorFor('printerId'),
        onTap: choosePrinter,
      ),
    ),
  ]);
}

// Energia e máquina

String energySummary(FormView view) {
  final calculation = view.state.calculation;
  return [
    formatPower(calculation.batch.averagePower),
    formatEnergy(calculation.cost?.energyKwh),
  ].join(' · ');
}

/// "Da A1 Mini, para PLA" quando a potência é a de um material usado.
String _powerOrigin(FormView view) {
  final calculation = view.state.calculation;
  final printer = calculation.printer;
  if (printer == null) return '';
  final used = {
    for (final line in calculation.materials)
      if (line.type case final type?) type.id,
  };
  final material = printer.materialPowers
      .where(
        (item) =>
            used.contains(item.materialTypeId) &&
            item.power == calculation.suggestions.averagePower,
      )
      .firstOrNull;
  return material == null
      ? 'Da ${printer.name}'
      : 'Da ${printer.name}, para ${material.materialName}';
}

Widget energySection(BuildContext context, FormView view) {
  final calculation = view.state.calculation;
  final printer = calculation.printer;
  final cost = calculation.cost;
  final maintenance = calculation.maintenance;
  final price = printer?.purchasePrice;
  final hours = printer?.lifespanHours;
  final perHour = formatCostPerHour(depreciationPerHour(price, hours));
  final maintenanceText = maintenance == null
      ? null
      : '${formatCostPerHour(maintenance.costPerHour)} '
            '(${maintenance.source == MaintenanceSource.printer ? 'da impressora' : 'geral'})';
  CfKeyValue pair(String label, String? value) => CfKeyValue(
    label: label,
    value: value,
    valueSemantics: value == null ? null : spokenText(value),
  );
  String? amount(CostComponent component) {
    final value = cost?.components[component]!.amount;
    return value == null ? null : formatMoney(value);
  }

  final tariff = view.state.sources.settings.energy.tariff;
  return _column([
    AdjustableField(
      view: view,
      field: 'averagePower',
      label: 'Potência média',
      unit: 'W',
      adjustment: view.values.averagePower,
      suggestion: calculation.suggestions.averagePower,
      format: formatPower,
      origin: _powerOrigin(view),
      apply: (value) => view.values.copyWith(averagePower: value),
    ),
    if (view.state.sources case EffectiveSources(powerToCheck: true))
      const CfNote(
        kind: CfNoteKind.warning,
        message:
            'Confira a potência: a impressora está arquivada e não tem '
            'sugestão atual.',
      ),
    // Só leitura: o valor vem do cadastro (RF-M008-15).
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        pair('Tarifa de energia', tariff == null ? null : formatTariff(tariff)),
        pair('Consumo', cost == null ? null : formatEnergy(cost.energyKwh)),
        pair('Custo de energia', amount(CostComponent.energy)),
        pair(
          'Depreciação por hora',
          price == null || hours == null ? null : perHour,
        ),
        if (price != null && hours != null)
          Text(
            '${formatMoney(price)} ÷ ${formatHours(hours)} da impressora',
            style: AppText.support.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        pair('Depreciação da impressão', amount(CostComponent.depreciation)),
        pair('Manutenção por hora', maintenanceText),
        pair('Custo de manutenção', amount(CostComponent.maintenance)),
      ],
    ),
    Wrap(
      spacing: AppSpacing.sm,
      children: [
        CfButton(
          label: 'Abrir Energia',
          variant: CfButtonVariant.text,
          onPressed: () => view.open(SettingsRoutes.energy('tariff')),
        ),
        if (printer != null)
          CfButton(
            label: 'Abrir impressora',
            variant: CfButtonVariant.text,
            onPressed: () => view.open(PrinterRoutes.edit(printer.id)),
          ),
      ],
    ),
  ]);
}

// Trabalho e extras

String workSummary(FormView view) {
  final batch = view.state.calculation.batch;
  return 'Reserva ${formatPercent(batch.failureRate)} · '
      'Embalagem ${formatMoney(batch.packagingPerPiece)}';
}

Widget workSection(FormView view) {
  final calculation = view.state.calculation;
  final values = view.values;
  final channel = calculation.channel?.name;
  return _column([
    _duration(
      view,
      'preparation',
      'Preparação',
      (value) => view.values.copyWith(preparation: value),
    ),
    _duration(
      view,
      'finishing',
      'Acabamento',
      (value) => view.values.copyWith(finishing: value),
    ),
    _duration(
      view,
      'assembly',
      'Montagem',
      (value) => view.values.copyWith(assembly: value),
    ),
    AdjustableField(
      view: view,
      field: 'failureRate',
      label: 'Reserva para falhas',
      unit: '%',
      adjustment: values.failureRate,
      suggestion: calculation.suggestions.failureRate,
      format: formatPercent,
      origin: 'Das configurações de produção',
      apply: (value) => view.values.copyWith(failureRate: value),
    ),
    AdjustableField(
      view: view,
      field: 'packaging',
      label: 'Embalagem por peça',
      prefix: r'R$',
      adjustment: values.packaging,
      suggestion: calculation.suggestions.packaging,
      format: formatMoney,
      origin: 'Do canal $channel',
      apply: (value) => view.values.copyWith(packaging: value),
    ),
    DecimalField.money(
      label: 'Outros custos do lote',
      controller: view.number('extraCosts'),
      focusNode: view.focusOf('extraCosts'),
      error: view.errorFor('extraCosts'),
      onChanged: (text) => view.typed(
        'extraCosts',
        text,
        view.values.copyWith(extraCosts: text),
      ),
    ),
    _plainText(
      view,
      'extraCostsDescription',
      'Descrição dos outros custos (opcional)',
      (text) => view.values.copyWith(extraCostsDescription: text),
      maxLength: 200,
    ),
  ]);
}

// Canal

String channelSummary(FormView view) {
  final calculation = view.state.calculation;
  final channel = calculation.channel;
  if (channel == null) return 'Sem canal';
  return '${channel.name} · '
      '${formatPercent(calculation.terms.commission)} + '
      '${formatPercent(calculation.terms.tax)}';
}

Widget channelSection(BuildContext context, FormView view) {
  final calculation = view.state.calculation;
  final values = view.values;
  final channel = calculation.channel;
  final suggestions = calculation.suggestions;
  final origin = 'Do canal ${channel?.name}';
  final basis = calculation.terms.fixedFeeBasis;

  Future<void> choose() async {
    final id = await showPickSheet(
      context,
      title: 'Canal',
      selected: values.channelId,
      options: [
        for (final item in view.state.sources.channels)
          (
            id: item.id,
            title: item.isArchived ? '${item.name} (arquivado)' : item.name,
            subtitle: item.isConfigured ? null : 'Não configurado',
          ),
      ],
    );
    if (id == null || view.cubit.isClosed) return;
    view.cubit.changeChannel(id);
  }

  Widget adjustable(
    String field,
    String label,
    Adjustment<String>? adjustment,
    Decimal? suggestion,
    SimulationValues Function(Adjustment<String>? value) apply, {
    bool money = false,
  }) => AdjustableField(
    view: view,
    field: field,
    label: label,
    prefix: money ? r'R$' : null,
    unit: money ? null : '%',
    adjustment: adjustment,
    suggestion: suggestion,
    format: money ? formatMoney : formatPercent,
    origin: origin,
    apply: apply,
  );

  return _column([
    KeyedSubtree(
      key: view.anchor('channelId'),
      child: CfSelectField(
        label: 'Canal',
        value: channel?.name,
        error: view.errorFor('channelId'),
        onTap: choose,
      ),
    ),
    if (view.state.channelUndo case final undo?)
      CfNote(
        kind: CfNoteKind.info,
        message:
            'As taxas e a margem ajustadas foram trocadas pelas do canal '
            '${undo.channelName}.',
        actionLabel: 'Desfazer',
        onAction: view.cubit.undoChannel,
      ),
    if (channel != null && !channel.isConfigured)
      CfNote(
        kind: CfNoteKind.warning,
        message:
            'Este canal não está configurado. Informe os valores ou configure '
            'o canal.',
        actionLabel: 'Abrir canal',
        onAction: () => view.open(ChannelRoutes.edit(channel.id, 'commission')),
      ),
    adjustable(
      'commission',
      'Comissão',
      values.commission,
      suggestions.commission,
      (value) => view.values.copyWith(commission: value),
    ),
    adjustable(
      'tax',
      'Imposto',
      values.tax,
      suggestions.tax,
      (value) => view.values.copyWith(tax: value),
    ),
    adjustable(
      'fixedFee',
      'Taxa fixa',
      values.fixedFee,
      suggestions.fixedFee,
      (value) => view.values.copyWith(fixedFee: value),
      money: true,
    ),
    Column(
      key: view.anchor('fixedFeeBasis'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Text(
          'Forma da taxa fixa',
          style: AppText.label.copyWith(color: context.colors.text),
        ),
        CfSegmented<FixedFeeBasis?>(
          options: _bases,
          value: basis,
          onChanged: (value) => view.cubit.change(
            view.values.copyWith(fixedFeeBasis: Adjustment(value)),
          ),
        ),
        if (values.fixedFeeBasis != null &&
            suggestions.fixedFeeBasis != null) ...[
          const CfStatus(CfStatusKind.adjusted),
          Align(
            alignment: Alignment.centerLeft,
            child: CfButton(
              label:
                  'Voltar ao sugerido (${_bases[suggestions.fixedFeeBasis]})',
              variant: CfButtonVariant.text,
              onPressed: () =>
                  view.cubit.change(view.values.copyWith(fixedFeeBasis: null)),
            ),
          ),
        ],
        if (view.errorFor('fixedFeeBasis') case final error?)
          CfFieldError(error),
      ],
    ),
    if (basis == FixedFeeBasis.perOrder)
      DecimalField(
        label: 'Unidades por pedido',
        controller: view.number('unitsPerOrder', decimals: 0),
        focusNode: view.focusOf('unitsPerOrder'),
        error: view.errorFor('unitsPerOrder'),
        onChanged: (text) => view.typed(
          'unitsPerOrder',
          text,
          view.values.copyWith(unitsPerOrder: text),
        ),
      ),
  ]);
}
