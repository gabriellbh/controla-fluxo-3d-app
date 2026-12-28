import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/authorship.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../../shared/forms/in_use_dialog.dart';
import '../../../../shared/forms/record_action.dart';
import '../../../../shared/forms/record_detail_scaffold.dart';
import '../../../settings/domain/settings.dart';
import '../../../settings/domain/settings_rules.dart';
import '../../domain/printer.dart';
import '../../domain/printer_rules.dart';
import '../printer_status.dart';
import '../printer_texts.dart';
import '../printers_area.dart';
import 'printer_detail_cubit.dart';

enum _Action { edit, setDefault, archive, reactivate, remove }

const _noDefault = 'O sistema fica sem impressora padrão.';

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
    settings: widget.deps.settings,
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
    context.go(PrinterRoutes.list);
  }

  /// Executa e trata o que é comum: excluída, conflito e falha.
  Future<void> _run(
    Future<ActionResult?> Function() action, {
    required String done,
    String? duplicate,
  }) async {
    setState(() => _error = null);
    final result = await action();
    if (result == null || !mounted) return;
    switch (result.error) {
      case null:
        _toast(done);
      case AppErrorCode.notFound:
        _leave('Este registro foi excluído.');
      case final code:
        setState(
          () => _error = code == AppErrorCode.duplicate
              ? duplicate ?? code.message
              : code.message,
        );
        if (code == AppErrorCode.conflict) await _cubit.refresh();
    }
  }

  Future<void> _archive(Printer printer) async {
    final confirmed = await showCfConfirm(
      context,
      title: 'Arquivar ${printer.name}?',
      message: [
        'Ela deixa de aparecer em novas simulações.',
        if (printer.isDefault) _noDefault,
      ].join(' '),
      confirmLabel: 'Arquivar impressora',
      cancelLabel: 'Cancelar',
    );
    if (!confirmed || !mounted) return;
    await _run(() => _cubit.archive(printer), done: 'Impressora arquivada.');
  }

  Future<void> _remove(Printer printer) async {
    final confirmed = await showCfConfirm(
      context,
      title: 'Excluir ${printer.name}?',
      message: [
        'A impressora não pode ser recuperada.',
        if (printer.isDefault) _noDefault,
      ].join(' '),
      confirmLabel: 'Excluir impressora',
      cancelLabel: 'Cancelar',
      kind: CfConfirmKind.destructive,
    );
    if (!confirmed || !mounted) return;
    setState(() => _error = null);
    final result = await _cubit.remove(printer);
    if (result == null || !mounted) return;
    switch (result.error) {
      case null || AppErrorCode.notFound:
        _leave('Impressora excluída.');
      case AppErrorCode.inUse:
        final archive = await showInUseDialog(
          context,
          title: '${printer.name} não pode ser excluída',
          message:
              'Ela está em uso. Você pode arquivá-la: ela sai das escolhas e '
              'o histórico continua.',
          archiveLabel: printer.isArchived ? null : 'Arquivar impressora',
        );
        if (archive && mounted) {
          await _run(
            () => _cubit.archive(printer),
            done: 'Impressora arquivada.',
          );
        }
      case final code:
        setState(() => _error = code.message);
    }
  }

  Future<void> _actions() async {
    final printer = _cubit.state.record?.printer;
    if (printer == null) return;
    final action = await showCfActionSheet<_Action>(
      context,
      title: printer.name,
      actions: [
        const CfAction(
          value: _Action.edit,
          label: 'Editar',
          icon: AppIcons.adjusted,
        ),
        if (!printer.isDefault && !printer.isArchived)
          const CfAction(
            value: _Action.setDefault,
            label: 'Definir como padrão',
            icon: AppIcons.favorite,
          ),
        printer.isArchived
            ? const CfAction(
                value: _Action.reactivate,
                label: 'Reativar',
                icon: AppIcons.unarchive,
              )
            : const CfAction(
                value: _Action.archive,
                label: 'Arquivar',
                icon: AppIcons.archived,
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
      case _Action.edit:
        await context.push(PrinterRoutes.edit(printer.info.id));
      case _Action.setDefault:
        await _run(
          () => _cubit.setDefault(printer),
          done: 'Impressora padrão definida.',
        );
      case _Action.archive:
        await _archive(printer);
      case _Action.reactivate:
        await _run(
          () => _cubit.reactivate(printer),
          done: 'Impressora reativada.',
          duplicate:
              'Já existe uma impressora ativa com este nome. Renomeie uma '
              'delas antes de reativar.',
        );
      case _Action.remove:
        await _remove(printer);
    }
  }

  Widget _value(String label, String formatted) => CfKeyValue(
    label: label,
    value: formatted,
    valueSemantics: spokenText(formatted),
  );

  /// A própria, ou a geral como apoio (RF-M006-08).
  String _maintenanceText(Decimal? own, MaintenanceInput? general) {
    if (own != null) return formatCostPerHour(own);
    if (general == null) return 'Usa o valor geral de manutenção.';
    final resolved = resolveMaintenance(own, general);
    return resolved == null
        ? 'Geral, não configurada'
        : 'Geral, ${formatCostPerHour(resolved.costPerHour)}';
  }

  List<Widget> _content(BuildContext context, PrinterDetail detail) {
    final (:printer, :types, :maintenance) = detail;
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
      if (_error != null) CfNote(kind: CfNoteKind.error, message: _error!),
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
        _maintenanceText(printer.maintenanceCostPerHour, maintenance),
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
    actions: [
      IconButton(
        onPressed: _actions,
        tooltip: 'Ações da impressora',
        icon: const Icon(AppIcons.actions),
      ),
    ],
    errorTitle: 'Não foi possível carregar a impressora',
    missingTitle: 'Esta impressora não existe mais',
    backLabel: 'Ver as impressoras',
    onBack: () => context.go(PrinterRoutes.list),
    builder: _content,
  );
}
