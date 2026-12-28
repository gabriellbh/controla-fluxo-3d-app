import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/decimal_math.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/authorship.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../../shared/forms/field_pair.dart';
import '../../../../shared/forms/in_use_dialog.dart';
import '../../../../shared/forms/record_action.dart';
import '../../../../shared/forms/record_detail_scaffold.dart';
import '../../domain/roll.dart';
import '../../domain/roll_rules.dart';
import '../materials_area.dart';
import 'roll_detail_cubit.dart';

enum _Action { duplicate, archive, reactivate, remove }

String _title(Roll roll) =>
    rollTitle(materialName: roll.material.name, color: roll.color);

String _label(Roll roll) => rollLabel(
  materialName: roll.material.name,
  brand: roll.brand,
  color: roll.color,
);

class RollDetailPage extends StatefulWidget {
  const RollDetailPage({required this.deps, required this.id, super.key});

  final MaterialsDeps deps;
  final String id;

  @override
  State<RollDetailPage> createState() => _RollDetailPageState();
}

class _RollDetailPageState extends State<RollDetailPage> {
  late final _cubit = RollDetailCubit(
    id: widget.id,
    rolls: widget.deps.rolls,
    types: widget.deps.types,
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
    context.go(MaterialRoutes.rolls);
  }

  /// Executa e trata o que é comum: excluído, conflito e falha.
  Future<void> _run(
    Future<ActionResult?> Function() action, {
    required String done,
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
        setState(() => _error = code.message);
        if (code == AppErrorCode.conflict) await _cubit.refresh();
    }
  }

  Future<void> _archive(Roll roll) async {
    final confirmed = await showCfConfirm(
      context,
      title: 'Arquivar ${_label(roll)}?',
      message: 'Ele deixa de aparecer em novas simulações.',
      confirmLabel: 'Arquivar rolo',
      cancelLabel: 'Cancelar',
    );
    if (!confirmed || !mounted) return;
    await _run(() => _cubit.archive(roll), done: 'Rolo arquivado.');
  }

  Future<void> _remove(Roll roll) async {
    final confirmed = await showCfConfirm(
      context,
      title: 'Excluir ${_label(roll)}?',
      message: 'O rolo não pode ser recuperado.',
      confirmLabel: 'Excluir rolo',
      cancelLabel: 'Cancelar',
      kind: CfConfirmKind.destructive,
    );
    if (!confirmed || !mounted) return;
    setState(() => _error = null);
    final result = await _cubit.remove(roll);
    if (result == null || !mounted) return;
    switch (result.error) {
      case null || AppErrorCode.notFound:
        _leave('Rolo excluído.');
      case AppErrorCode.inUse:
        final archive = await showInUseDialog(
          context,
          title: '${_label(roll)} não pode ser excluído',
          message:
              'Ele está em uso. Você pode arquivá-lo: ele sai das escolhas e '
              'o histórico continua.',
          archiveLabel: roll.isArchived ? null : 'Arquivar rolo',
        );
        if (archive && mounted) {
          await _run(() => _cubit.archive(roll), done: 'Rolo arquivado.');
        }
      case final code:
        setState(() => _error = code.message);
    }
  }

  /// Mostra o valor atual e o novo; no conflito, pergunta de novo com o que
  /// está gravado agora (RF-M005-07).
  Future<void> _useAsDefault(Roll first) async {
    var roll = first;
    while (true) {
      final current = roll.material.defaultCostPerKg;
      final next = formatCostPerKg(defaultCostFrom(roll.cost));
      final confirmed = await showCfDialog<bool>(
        context,
        title: 'Mudar o custo padrão de ${roll.material.name}?',
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Text(
              '${current == null ? 'Não informado' : formatCostPerKg(current)}'
              ' → $next',
            ),
            const Text('Vale para novas simulações. As salvas não mudam.'),
          ],
        ),
        actions: (dialog) => [
          CfButton(
            label: 'Usar $next',
            onPressed: () => Navigator.pop(dialog, true),
          ),
          CfButton(
            label: 'Cancelar',
            variant: CfButtonVariant.secondary,
            onPressed: () => Navigator.pop(dialog, false),
          ),
        ],
      );
      if (confirmed != true || !mounted) return;
      setState(() => _error = null);
      final result = await _cubit.useAsDefault(roll);
      if (result == null || !mounted) return;
      if (result.error == null) return _toast('Custo padrão atualizado.');
      await _cubit.refresh();
      if (!mounted) return;
      final fresh = _cubit.state.record;
      if (result.error != AppErrorCode.conflict || fresh == null) {
        setState(() => _error = result.error!.message);
        return;
      }
      if (_isDefault(fresh)) return;
      roll = fresh;
    }
  }

  bool _isDefault(Roll roll) {
    final current = roll.material.defaultCostPerKg;
    return current != null &&
        compareDecimals(current, defaultCostFrom(roll.cost)) == 0;
  }

  Future<void> _actions() async {
    final roll = _cubit.state.record;
    if (roll == null) return;
    final action = await showCfActionSheet<_Action>(
      context,
      title: _title(roll),
      actions: [
        const CfAction(
          value: _Action.duplicate,
          label: 'Duplicar',
          icon: AppIcons.duplicate,
        ),
        roll.isArchived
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
      case _Action.duplicate:
        await context.push(MaterialRoutes.duplicate(roll.info.id));
      case _Action.archive:
        await _archive(roll);
      case _Action.reactivate:
        await _run(() => _cubit.reactivate(roll), done: 'Rolo reativado.');
      case _Action.remove:
        await _remove(roll);
    }
  }

  Widget _value(String label, String formatted, {bool strong = false}) =>
      CfKeyValue(
        label: label,
        value: formatted,
        valueSemantics: spokenText(formatted),
        strong: strong,
      );

  @override
  Widget build(BuildContext context) => RecordDetailScaffold<Roll>(
    cubit: _cubit,
    title: 'Rolo',
    titleOf: _title,
    actions: [
      IconButton(
        onPressed: _actions,
        tooltip: 'Ações do rolo',
        icon: const Icon(AppIcons.actions),
      ),
    ],
    errorTitle: 'Não foi possível carregar o rolo',
    missingTitle: 'Este rolo não existe mais',
    backLabel: 'Ver os rolos',
    onBack: () => context.go(MaterialRoutes.rolls),
    builder: (context, roll) {
      final secondary = AppText.support.copyWith(
        color: context.colors.textSecondary,
      );
      final perGram = formatCostPerGram(rollCostPerGram(roll.cost));
      return [
        if (_error != null) CfNote(kind: CfNoteKind.error, message: _error!),
        CfHeroValue(
          label: 'Custo por grama',
          value: perGram.replaceFirst('/g', ''),
          valueSemantics: spokenText(perGram),
          support: formatCostPerKg(rollCostPerKg(roll.cost)),
        ),
        if (roll.isArchived) const CfStatus(CfStatusKind.archived),
        const SizedBox(height: AppSpacing.md),
        FieldPair(
          CfButton(
            label: 'Editar',
            icon: AppIcons.adjusted,
            variant: CfButtonVariant.secondary,
            compact: true,
            onPressed: () =>
                context.push(MaterialRoutes.editRoll(roll.info.id)),
          ),
          _isDefault(roll)
              ? Text(
                  'Este já é o custo padrão de ${roll.material.name}.',
                  style: secondary,
                )
              : CfButton(
                  label: 'Usar como padrão',
                  icon: AppIcons.favorite,
                  variant: CfButtonVariant.secondary,
                  compact: true,
                  onPressed: () => _useAsDefault(roll),
                ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (roll.brand != null) CfKeyValue(label: 'Marca', value: roll.brand),
        _value('Peso', formatWeight(roll.cost.netWeight)),
        _value('Preço', formatMoney(roll.cost.purchasePrice)),
        _value('Frete', formatMoney(roll.cost.shippingCost)),
        _value(
          'Custo total',
          formatMoney(rollTotalCost(roll.cost)),
          strong: true,
        ),
        _value('Compra', formatDate(roll.purchaseDate)),
        if (roll.notes != null)
          CfKeyValue(label: 'Observações', value: roll.notes),
        const SizedBox(height: AppSpacing.lg),
        Text(formatAuthorship(roll.info), style: secondary),
      ];
    },
  );
}
