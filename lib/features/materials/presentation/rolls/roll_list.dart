import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../core/records.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/lists/list_search_field.dart';
import '../../../../shared/lists/paged_list_cubit.dart';
import '../../../../shared/lists/paged_list_view.dart';
import '../../domain/material_type.dart';
import '../../domain/roll.dart';
import '../../domain/roll_repository.dart';
import '../materials_area.dart';
import 'roll_filter_sheet.dart';
import 'roll_row.dart';

/// Lista de rolos. Relê também quando um tipo muda, por causa do nome.
class RollListCubit extends PagedListCubit<RollSummary, RollFilters> {
  RollListCubit(
    RollRepository repository,
    RecordChanges changes, {
    super.filters = const RollFilters(),
  }) : super(
         load: repository.list,
         idOf: (roll) => roll.id,
         changes: changes,
         entity: 'roll',
       ) {
    _types = changes.of('materialType').listen((_) => unawaited(reload()));
  }

  late final StreamSubscription<RecordChange> _types;

  @override
  Future<void> close() async {
    await _types.cancel();
    return super.close();
  }
}

class RollList extends StatefulWidget {
  const RollList({required this.deps, this.request, super.key});

  final MaterialsDeps deps;

  /// Filtros pedidos de fora; um pedido novo substitui os atuais.
  final RollFilters? request;

  @override
  State<RollList> createState() => _RollListState();
}

class _RollListState extends State<RollList> {
  late final _cubit = RollListCubit(widget.deps.rolls, widget.deps.changes);

  @override
  void initState() {
    super.initState();
    final request = widget.request;
    unawaited(request == null ? _cubit.load() : _cubit.applyFilters(request));
  }

  @override
  void didUpdateWidget(RollList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final request = widget.request;
    if (request != null && !identical(request, oldWidget.request)) {
      unawaited(_cubit.applyFilters(request));
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  /// Sem os tipos, o filtro de tipo fica desativado e o resto funciona.
  Future<List<MaterialTypeOption>?> _types() async {
    try {
      return await widget.deps.types.options();
    } on Object {
      return null;
    }
  }

  Future<void> _filter() async {
    final types = await _types();
    if (!mounted) return;
    final chosen = await showRollFilterSheet(
      context,
      current: _cubit.state.filters,
      types: types,
    );
    if (chosen != null && !_cubit.isClosed) await _cubit.applyFilters(chosen);
  }

  Widget _header() {
    final search = ListSearchField(cubit: _cubit, hint: 'Buscar marca ou cor');
    final filters =
        BlocBuilder<
          PagedListCubit<RollSummary, RollFilters>,
          PagedListState<RollSummary, RollFilters>
        >(
          bloc: _cubit,
          builder: (context, state) =>
              CfFilterButton(count: state.filters.activeCount, onTap: _filter),
        );
    return isLargeText(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [search, filters],
          )
        : Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(child: search),
              filters,
            ],
          );
  }

  @override
  Widget build(BuildContext context) => PagedListView(
    cubit: _cubit,
    header: _header(),
    itemBuilder: (context, roll) => RollRow(roll: roll),
    emptyTitle: 'Nenhum rolo ativo',
    emptyMessage: 'Cadastre a compra para saber o custo por grama.',
    createLabel: 'Novo rolo',
    onCreate: () => context.push(MaterialRoutes.newRoll),
    emptyFilteredTitle: 'Nenhum rolo com esses filtros',
    errorTitle: 'Não foi possível carregar os rolos',
  );
}
