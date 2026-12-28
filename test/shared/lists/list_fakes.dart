import 'dart:async';

import 'package:controla_fluxo_3d/core/page_result.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/shared/lists/paged_list_cubit.dart';

typedef Item = ({String id, String name});

final class Filters implements ListFilters {
  const Filters({this.onlyActive = false});

  final bool onlyActive;

  @override
  int get activeCount => onlyActive ? 1 : 0;

  @override
  String get summary => onlyActive ? 'Só ativos' : '';
}

typedef Call = ({int page, int size, String search, bool onlyActive});

/// Repositório em memória. Com [hold], cada leitura espera ser liberada.
class FakeList {
  FakeList([int count = 0])
    : items = [for (var i = 1; i <= count; i++) item(i)];

  static Item item(int i) => (id: '$i', name: 'Item $i');

  List<Item> items;
  final calls = <Call>[];
  final changes = RecordChanges();
  bool hold = false;
  final pending = <Completer<void>>[];
  Object? failure;

  Future<PageResult<Item>> load(ListQuery<Filters> query) async {
    calls.add((
      page: query.page,
      size: query.size,
      search: query.search,
      onlyActive: query.filters.onlyActive,
    ));
    // O resultado é o do momento do pedido, como no banco.
    final found = items.where((i) => i.name.contains(query.search)).toList();
    final error = failure;
    if (hold) {
      final gate = Completer<void>();
      pending.add(gate);
      await gate.future;
    }
    if (error != null) throw error;
    return PageResult(
      found.skip((query.page - 1) * query.size).take(query.size).toList(),
      found.length,
    );
  }

  PagedListCubit<Item, Filters> cubit() => PagedListCubit(
    load: load,
    idOf: (item) => item.id,
    filters: const Filters(),
    changes: changes,
    entity: 'item',
  );
}
