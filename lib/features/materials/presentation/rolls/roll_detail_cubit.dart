import 'dart:async';

import '../../../../core/records.dart';
import '../../../../shared/forms/record_action.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../domain/material_type_repository.dart';
import '../../domain/roll.dart';
import '../../domain/roll_repository.dart';
import '../../domain/roll_rules.dart';

/// Um rolo aberto e as ações sobre ele. Relê também quando um tipo muda, por
/// causa do nome e do custo padrão.
class RollDetailCubit extends RecordDetailCubit<Roll> with SingleAction {
  RollDetailCubit({
    required super.id,
    required this._rolls,
    required this._types,
    required RecordChanges changes,
  }) : super(read: () => _rolls.find(id), changes: changes, entity: 'roll') {
    _typeChanges = changes
        .of('materialType')
        .listen((_) => unawaited(refresh()));
  }

  final RollRepository _rolls;
  final MaterialTypeRepository _types;
  late final StreamSubscription<RecordChange> _typeChanges;

  Future<ActionResult?> archive(Roll roll) =>
      act(() => _rolls.archive(roll.info.target));

  Future<ActionResult?> reactivate(Roll roll) =>
      act(() => _rolls.reactivate(roll.info.target));

  Future<ActionResult?> remove(Roll roll) =>
      act(() => _rolls.remove(roll.info.id));

  /// Com a versão do tipo lida junto do rolo, para não sobrescrever.
  Future<ActionResult?> useAsDefault(Roll roll) => act(
    () => _types.setDefaultCost((
      id: roll.material.id,
      version: roll.material.version,
    ), defaultCostFrom(roll.cost)),
  );

  @override
  Future<void> close() async {
    await _typeChanges.cancel();
    return super.close();
  }
}
