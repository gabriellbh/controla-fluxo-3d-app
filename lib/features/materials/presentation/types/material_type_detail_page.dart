import 'dart:async';

import 'package:flutter/material.dart' hide MaterialType;
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/records.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/authorship.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../../../shared/forms/record_detail_scaffold.dart';
import '../../domain/material_type.dart';
import '../../domain/roll.dart';
import '../materials_area.dart';
import '../rolls/roll_row.dart';

typedef _Detail = ({MaterialType type, List<RollSummary> recent});

const _recentCount = 5;

/// O tipo e os rolos mais recentes dele (RF-M005-06).
class MaterialTypeDetailPage extends StatefulWidget {
  const MaterialTypeDetailPage({
    required this.deps,
    required this.id,
    super.key,
  });

  final MaterialsDeps deps;
  final String id;

  @override
  State<MaterialTypeDetailPage> createState() => _MaterialTypeDetailPageState();
}

class _MaterialTypeDetailPageState extends State<MaterialTypeDetailPage> {
  late final _cubit = RecordDetailCubit<_Detail>(
    read: _read,
    id: widget.id,
    changes: widget.deps.changes,
    entity: 'materialType',
  )..refresh();
  late final StreamSubscription<RecordChange> _rolls;

  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _rolls = widget.deps.changes
        .of('roll')
        .listen((_) => unawaited(_cubit.refresh()));
  }

  @override
  void dispose() {
    unawaited(_rolls.cancel());
    _cubit.close();
    super.dispose();
  }

  Future<_Detail> _read() async {
    final type = await widget.deps.types.find(widget.id);
    final rolls = await widget.deps.rolls.list((
      page: 1,
      size: _recentCount,
      search: '',
      filters: RollFilters(
        type: (id: type.info.id, name: type.name),
        status: RollStatus.all,
      ),
    ));
    return (type: type, recent: rolls.items);
  }

  void _leave(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    context.go(MaterialRoutes.types);
  }

  Future<void> _remove(MaterialType type) async {
    if (_busy) return;
    final confirmed = await showCfConfirm(
      context,
      title: 'Excluir ${type.name}?',
      message: 'O tipo não pode ser recuperado.',
      confirmLabel: 'Excluir tipo',
      cancelLabel: 'Cancelar',
      kind: CfConfirmKind.destructive,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.deps.types.remove(widget.id);
      if (mounted) _leave('Tipo excluído.');
    } on AppError catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      switch (error.code) {
        case AppErrorCode.notFound:
          _leave('Este registro foi excluído.');
        case AppErrorCode.inUse:
          await showCfDialog<void>(
            context,
            title: '${type.name} não pode ser excluído',
            content: const Text(
              'Este tipo está em uso por rolos ou impressoras, inclusive '
              'arquivados, e não pode ser excluído.',
            ),
            actions: (dialog) => [
              CfButton(
                label: 'Voltar',
                variant: CfButtonVariant.secondary,
                onPressed: () => Navigator.pop(dialog),
              ),
            ],
          );
        case _:
          setState(() => _error = error.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) => RecordDetailScaffold<_Detail>(
    cubit: _cubit,
    title: 'Tipo de material',
    errorTitle: 'Não foi possível carregar o tipo',
    missingTitle: 'Este tipo não existe mais',
    backLabel: 'Ver os tipos',
    onBack: () => context.go(MaterialRoutes.types),
    builder: (context, detail) {
      final (:type, :recent) = detail;
      final cost = formatCostPerKg(type.defaultCostPerKg);
      final secondary = AppText.support.copyWith(
        color: context.colors.textSecondary,
      );
      return [
        if (_error != null) CfNote(kind: CfNoteKind.error, message: _error!),
        Text(type.name, style: AppText.title),
        const SizedBox(height: AppSpacing.md),
        CfHeroValue(
          label: 'Custo padrão',
          value: cost,
          valueSemantics: spokenText(cost),
          support: type.defaultCostPerKg == null
              ? 'Sem custo padrão'
              : 'Atualizado em ${formatDate(type.defaultCostUpdatedAt)}',
        ),
        const SizedBox(height: AppSpacing.lg),
        CfButton(
          label: 'Editar',
          icon: AppIcons.adjusted,
          variant: CfButtonVariant.secondary,
          compact: true,
          onPressed: () => context.push(MaterialRoutes.editType(type.info.id)),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Rolos recentes', style: AppText.section),
        if (recent.isEmpty)
          Text('Nenhum rolo deste tipo.', style: secondary)
        else ...[
          for (final roll in recent) RollRow(roll: roll),
          CfButton(
            label: 'Ver todos os rolos',
            variant: CfButtonVariant.text,
            compact: true,
            onPressed: () => context.go(
              Uri(
                path: MaterialRoutes.rolls,
                queryParameters: {'type': type.info.id, 'name': type.name},
              ).toString(),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(formatAuthorship(type.info), style: secondary),
        const SizedBox(height: AppSpacing.lg),
        CfButton(
          label: 'Excluir',
          icon: AppIcons.delete,
          variant: CfButtonVariant.danger,
          compact: true,
          loading: _busy,
          onPressed: () => _remove(type),
        ),
      ];
    },
  );
}
