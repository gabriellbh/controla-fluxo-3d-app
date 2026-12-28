import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/records.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../../shared/lists/paged_list_cubit.dart';
import '../../../../shared/lists/paged_list_view.dart';
import '../../domain/material_type.dart';
import '../../domain/material_type_repository.dart';
import '../materials_area.dart';

/// Lista de tipos. Relê também quando um rolo muda, por causa da contagem.
class MaterialTypeListCubit
    extends PagedListCubit<MaterialTypeSummary, NoFilters> {
  MaterialTypeListCubit(
    MaterialTypeRepository repository,
    RecordChanges changes,
  ) : super(
        load: repository.list,
        idOf: (type) => type.id,
        filters: const NoFilters(),
        changes: changes,
        entity: 'materialType',
      ) {
    _rolls = changes.of('roll').listen((_) => unawaited(reload()));
  }

  late final StreamSubscription<RecordChange> _rolls;

  @override
  Future<void> close() async {
    await _rolls.cancel();
    return super.close();
  }
}

String? _rollCount(int? active, int? archived) {
  if (active == null || archived == null) return null;
  String count(int n, [String suffix = '']) => n == 1
      ? '1 rolo$suffix'
      : '$n rolos${suffix.isEmpty ? '' : '${suffix}s'}';
  if (active > 0) return count(active);
  if (archived > 0) return count(archived, ' arquivado');
  return 'Nenhum rolo';
}

class MaterialTypeList extends StatefulWidget {
  const MaterialTypeList({required this.deps, super.key});

  final MaterialsDeps deps;

  @override
  State<MaterialTypeList> createState() => _MaterialTypeListState();
}

class _MaterialTypeListState extends State<MaterialTypeList> {
  late final _cubit = MaterialTypeListCubit(
    widget.deps.types,
    widget.deps.changes,
  )..load();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Widget _row(BuildContext context, MaterialTypeSummary type) {
    final cost = formatCostPerKg(type.defaultCostPerKg);
    return CfListRow(
      title: type.name,
      value: cost,
      valueSemantics: spokenText(cost),
      subtitle: [
        ?_rollCount(type.activeRolls, type.archivedRolls),
        if (type.defaultCostPerKg == null)
          'Sem custo padrão'
        else if (type.defaultCostUpdatedAt != null)
          'atualizado em ${formatDate(type.defaultCostUpdatedAt)}',
      ].join(' · '),
      showChevron: true,
      onTap: () => context.push(MaterialRoutes.type(type.id)),
    );
  }

  @override
  Widget build(BuildContext context) => PagedListView(
    cubit: _cubit,
    itemBuilder: _row,
    emptyTitle: 'Nenhum tipo de material',
    emptyMessage: 'Os tipos organizam os rolos e as potências.',
    createLabel: 'Novo tipo',
    onCreate: () => context.push(MaterialRoutes.newType),
    emptyFilteredTitle: 'Nenhum tipo com essa busca',
    errorTitle: 'Não foi possível carregar os tipos',
  );
}
