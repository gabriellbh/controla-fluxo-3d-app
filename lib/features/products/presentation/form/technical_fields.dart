import 'package:flutter/material.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../core/decimal.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/fields/decimal_field.dart';
import '../../../materials/presentation/materials_area.dart';
import '../../../simulations/domain/simulation.dart';
import '../../../simulations/presentation/form/material_sheet.dart';
import '../../../simulations/presentation/form/pick_sheet.dart';
import '../../domain/product.dart';
import 'form_fields.dart';
import 'product_values.dart';

/// Os dados técnicos opcionais. [changed] avisa o formulário do campo mexido.
class TechnicalFields extends StatelessWidget {
  const TechnicalFields({
    required this.technical,
    required this.sources,
    required this.saved,
    required this.errors,
    required this.focus,
    required this.changed,
    required this.open,
    super.key,
  });

  final TechnicalControllers technical;
  final SimulationSources sources;

  /// Os itens já salvos continuam oferecidos, mesmo arquivados.
  final TechnicalData? saved;
  final Map<String, String> errors;
  final FocusNode Function(String field) focus;
  final ValueChanged<String> changed;

  /// Abre um cadastro por cima e relê os dados ao voltar.
  final Future<void> Function(String path) open;

  Future<void> _printer(BuildContext context) async {
    final id = await showPickSheet(
      context,
      title: 'Impressora',
      selected: technical.printerId,
      options: [
        for (final item in sources.printers)
          (id: item.id, title: item.name, subtitle: null),
      ],
    );
    if (id == null) return;
    technical.printerId = id;
    changed('printer');
  }

  String? _printerName() =>
      sources.printers
          .where((item) => item.id == technical.printerId)
          .firstOrNull
          ?.name ??
      (saved != null && saved!.printerId == technical.printerId
          ? '${saved!.printerName} (arquivada)'
          : null);

  String? _materialName(MaterialLine line) {
    final type = sources.materialTypes
        .where((item) => item.id == line.materialTypeId)
        .firstOrNull;
    final kept = saved?.materials
        .where((m) => m.materialTypeId == line.materialTypeId)
        .firstOrNull;
    final name = type?.name ?? kept?.materialName;
    if (name == null) return null;
    final rollId = line.rollId;
    if (rollId == null) return '$name · custo padrão';
    final label = savedOrCurrentRollLabel(rollId, sources, saved);
    return sources.rolls.any((roll) => roll.id == rollId)
        ? label
        : '$label (arquivado)';
  }

  Future<void> _material(BuildContext context, int index) async {
    final line = technical.materials[index];
    final keptRoll = saved?.materials
        .where((m) => m.rollId != null && m.rollId == line.rollId)
        .firstOrNull;
    final pick = await showMaterialSheet(
      context,
      types: sources.materialTypes,
      rolls: sources.rolls,
      archived:
          keptRoll == null || sources.rolls.any((r) => r.id == keptRoll.rollId)
          ? null
          : (
              id: keptRoll.rollId!,
              materialTypeId: keptRoll.materialTypeId,
              label: keptRoll.rollLabel!,
            ),
      selected: line.materialTypeId == null
          ? null
          : (materialTypeId: line.materialTypeId!, rollId: line.rollId),
    );
    if (pick == null) return;
    final choice = pick.choice;
    if (choice == null) return open(MaterialRoutes.newRoll);
    line
      ..materialTypeId = choice.materialTypeId
      ..rollId = choice.rollId;
    changed('materials.$index.type');
  }

  Widget _duration(
    String field,
    String label,
    DurationControllers controllers,
  ) => CfDurationField(
    label: label,
    hours: controllers.hours,
    minutes: controllers.minutes,
    hoursFocus: focus(field),
    error: errors[field],
    onChanged: () => changed(field),
  );

  Widget _decimal(String field, Widget Function(FocusNode node) build) =>
      build(focus(field));

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.lg,
    children: [
      CfSelectField(
        label: 'Impressora',
        value: _printerName(),
        error: errors['printer'],
        onTap: () => _printer(context),
      ),
      _decimal(
        'pieces',
        (node) => DecimalField(
          label: 'Peças no lote',
          controller: technical.pieces,
          focusNode: node,
          error: errors['pieces'],
          onChanged: (_) => changed('pieces'),
        ),
      ),
      _duration('printTime', 'Tempo de impressão', technical.printTime),
      _duration('preparation', 'Preparação', technical.preparation),
      _duration('finishing', 'Acabamento', technical.finishing),
      _duration('assembly', 'Montagem', technical.assembly),
      for (final (index, line) in technical.materials.indexed) ...[
        CfSelectField(
          label: 'Material ${index + 1}',
          value: _materialName(line),
          error: errors['materials.$index.type'],
          onTap: () => _material(context, index),
        ),
        _decimal(
          'materials.$index.weight',
          (node) => DecimalField.weight(
            label: 'Peso do material ${index + 1}',
            controller: line.weight,
            focusNode: node,
            error: errors['materials.$index.weight'],
            onChanged: (_) => changed('materials.$index.weight'),
          ),
        ),
        if (technical.materials.length > 1)
          Align(
            alignment: Alignment.centerLeft,
            child: CfButton(
              label: 'Remover material ${index + 1}',
              variant: CfButtonVariant.text,
              onPressed: () {
                technical.materials.removeAt(index);
                changed('materials.$index.weight');
              },
            ),
          ),
      ],
      Align(
        alignment: Alignment.centerLeft,
        child: CfButton(
          label: 'Adicionar material',
          icon: AppIcons.add,
          variant: CfButtonVariant.text,
          onPressed: () {
            technical.materials.add(MaterialLine());
            changed('materials');
          },
        ),
      ),
      _decimal(
        'failureRate',
        (node) => DecimalField.percent(
          label: 'Reserva para falhas',
          controller: technical.failureRate,
          focusNode: node,
          error: errors['failureRate'],
          onChanged: (_) => changed('failureRate'),
        ),
      ),
      _decimal(
        'extraCosts',
        (node) => DecimalField.money(
          label: 'Outros custos do lote',
          optional: true,
          controller: technical.extraCosts,
          focusNode: node,
          error: errors['extraCosts'],
          onChanged: (_) => changed('extraCosts'),
        ),
      ),
      CfField(
        label: 'Descrição dos outros custos (opcional)',
        controller: technical.extraDescription,
        focusNode: focus('extraDescription'),
        error: errors['extraDescription'],
        onChanged: (_) => changed('extraDescription'),
      ),
    ],
  );
}

/// A reserva com que a seção começa e a impressora padrão.
({String? printerId, Decimal failureRate}) technicalDefaults(
  SimulationSources sources,
) => (
  printerId: sources.printers.where((item) => item.isDefault).firstOrNull?.id,
  failureRate: sources.settings.production.failureRate,
);
