import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/authorship.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../../shared/forms/record_detail_scaffold.dart';
import '../../domain/printer_rules.dart';
import '../printer_status.dart';
import '../printer_texts.dart';
import '../printers_area.dart';
import 'printer_detail_cubit.dart';

class PrinterDetailPage extends StatefulWidget {
  const PrinterDetailPage({required this.deps, required this.id, super.key});

  final PrintersDeps deps;
  final String id;

  @override
  State<PrinterDetailPage> createState() => _PrinterDetailPageState();
}

class _PrinterDetailPageState extends State<PrinterDetailPage> {
  late final _cubit = PrinterDetailCubit(
    id: widget.id,
    printers: widget.deps.printers,
    types: widget.deps.types,
    changes: widget.deps.changes,
  )..refresh();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Widget _value(String label, String formatted) => CfKeyValue(
    label: label,
    value: formatted,
    valueSemantics: spokenText(formatted),
  );

  List<Widget> _content(BuildContext context, PrinterDetail detail) {
    final (:printer, :types) = detail;
    final missing = missingForSimulation(
      purchasePrice: printer.purchasePrice,
      lifespanHours: printer.lifespanHours,
      defaultPower: printer.defaultPower,
    );
    final powers = {
      for (final item in printer.materialPowers)
        item.materialTypeId: item.power,
    };
    return [
      Wrap(
        spacing: AppSpacing.md,
        children: [
          printerStatus(
            archived: printer.isArchived,
            complete: missing.isEmpty,
          ),
          if (printer.isDefault) const CfStatus(CfStatusKind.isDefault),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      if (missing.isNotEmpty) ...[
        CfNote(
          kind: CfNoteKind.warning,
          title: '${missingText(missing)}.',
          message:
              'Sem ${missing.length == 1 ? 'esse dado' : 'eles'}, as '
              'simulações com esta impressora não mostram o preço.',
        ),
        const SizedBox(height: AppSpacing.sm),
        CfButton(
          label: 'Completar cadastro',
          onPressed: () => context.push(
            PrinterRoutes.edit(printer.info.id, missing.first.name),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      if (printer.hasEstimatedPower) ...[
        const CfNote(
          kind: CfNoteKind.info,
          message:
              'Estimativas iniciais. Ajuste-as conforme o consumo da sua '
              'impressora.',
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      if (printer.manufacturer != null)
        CfKeyValue(label: 'Fabricante', value: printer.manufacturer),
      if (printer.model != null)
        CfKeyValue(label: 'Modelo', value: printer.model),
      _value('Valor de aquisição', formatMoney(printer.purchasePrice)),
      _value('Vida útil', formatHours(printer.lifespanHours)),
      _value(
        'Depreciação por hora',
        formatCostPerHour(
          depreciationPerHour(printer.purchasePrice, printer.lifespanHours),
        ),
      ),
      _value('Potência padrão', formatPower(printer.defaultPower)),
      _value('Potência máxima', formatPower(printer.maxPower)),
      _value('Potência em standby', formatPower(printer.standbyPower)),
      _value(
        'Manutenção',
        printer.maintenanceCostPerHour == null
            ? 'Usa o valor geral de manutenção.'
            : formatCostPerHour(printer.maintenanceCostPerHour),
      ),
      if (printer.notes != null)
        CfKeyValue(label: 'Observações', value: printer.notes),
      const SizedBox(height: AppSpacing.xl),
      Text('Potência por material', style: AppText.section),
      for (final type in types) _value(type.name, formatPower(powers[type.id])),
      const SizedBox(height: AppSpacing.lg),
      Text(
        formatAuthorship(printer.info),
        style: AppText.support.copyWith(color: context.colors.textSecondary),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => RecordDetailScaffold<PrinterDetail>(
    cubit: _cubit,
    title: 'Impressora',
    titleOf: (detail) => detail.printer.name,
    errorTitle: 'Não foi possível carregar a impressora',
    missingTitle: 'Esta impressora não existe mais',
    backLabel: 'Ver as impressoras',
    onBack: () => context.go(PrinterRoutes.list),
    builder: _content,
  );
}
