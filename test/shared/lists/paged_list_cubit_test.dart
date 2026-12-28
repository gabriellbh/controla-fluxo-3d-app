import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/shared/lists/paged_list_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'list_fakes.dart';

void main() {
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('RF-M003-10: 20 por vez, até o total', () async {
    final list = FakeList(45);
    final cubit = list.cubit();
    await cubit.load();
    expect(cubit.state.status, ListStatus.ready);
    expect((cubit.state.items.length, cubit.state.total), (20, 45));
    expect(cubit.state.hasMore, isTrue);

    await cubit.loadMore();
    await cubit.loadMore();
    expect(cubit.state.items.length, 45);
    expect(cubit.state.hasMore, isFalse);
    await cubit.loadMore();
    expect(list.calls.map((c) => c.page), [1, 2, 3]);
  });

  test('RF-M003-10: puxar recomeça da primeira página', () async {
    final list = FakeList(45);
    final cubit = list.cubit();
    await cubit.load();
    await cubit.loadMore();
    await cubit.refresh();

    expect(cubit.state.items.length, 20);
    expect(list.calls.last.page, 1);
  });

  test('RN-M003-01: item repetido entre páginas aparece uma vez', () async {
    final list = FakeList(30);
    final cubit = list.cubit();
    await cubit.load();
    // Alguém criou um registro: tudo desce uma posição.
    list.items = [FakeList.item(99), ...list.items];
    await cubit.loadMore();

    final ids = cubit.state.items.map((i) => i.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('RN-M003-01: página vazia encerra, mesmo com total maior', () async {
    final list = FakeList(30);
    final cubit = list.cubit();
    await cubit.load();
    list.items = list.items.sublist(0, 10);
    await cubit.loadMore();

    expect(cubit.state.hasMore, isFalse);
  });

  test('RF-M003-12: resposta antiga nunca substitui a nova', () async {
    final list = FakeList(3)..hold = true;
    final cubit = list.cubit();
    final first = cubit.load();
    final second = cubit.applyFilters(const Filters(onlyActive: true));
    list.items = [FakeList.item(9)];
    final third = cubit.refresh();

    list.pending[2].complete();
    await third;
    list.pending[0].complete();
    list.pending[1].complete();
    await Future.wait([first, second]);

    expect(cubit.state.items.map((i) => i.id), ['9']);
    expect(cubit.state.status, ListStatus.ready);
  });

  test('RF-M003-14: falha ao carregar mais mantém os itens', () async {
    final list = FakeList(45);
    final cubit = list.cubit();
    await cubit.load();
    list.failure = const AppError(AppErrorCode.unavailable);
    await cubit.loadMore();

    expect(cubit.state.items.length, 20);
    expect(cubit.state.moreStatus, MoreStatus.failed);
    expect(cubit.state.status, ListStatus.ready);

    list.failure = null;
    await cubit.loadMore();
    expect(cubit.state.items.length, 40);
    expect(cubit.state.moreStatus, MoreStatus.idle);
  });

  test('RF-M003-10: falha na primeira carga e nova tentativa', () async {
    final list = FakeList(2)
      ..failure = const AppError(AppErrorCode.unavailable);
    final cubit = list.cubit();
    await cubit.load();
    expect(cubit.state.status, ListStatus.failed);
    expect(cubit.state.error, AppErrorCode.unavailable);

    list.failure = null;
    await cubit.load();
    expect(cubit.state.status, ListStatus.ready);
    expect(cubit.state.items.length, 2);
  });

  test('DA7: mudança da entidade relê até o ponto carregado', () async {
    final list = FakeList(45);
    final cubit = list.cubit();
    await cubit.load();
    await cubit.loadMore();

    list.items[0] = (id: '1', name: 'Item 1 editado');
    list.changes.publish('item', '1');
    await settle();

    expect(cubit.state.items.length, 40);
    expect(cubit.state.items.first.name, 'Item 1 editado');
    expect((list.calls.last.page, list.calls.last.size), (1, 40));

    final before = list.calls.length;
    list.changes.publish('outra', '1');
    await settle();
    expect(list.calls.length, before);
    await cubit.close();
  });

  test('DA7: acima de 100 itens, só avisa que há mudanças', () async {
    final list = FakeList(200);
    final cubit = list.cubit();
    await cubit.load();
    for (var i = 0; i < 5; i++) {
      await cubit.loadMore();
    }
    final before = list.calls.length;

    list.changes.publish('item', '1');
    await settle();
    expect(list.calls.length, before);
    expect(cubit.state.stale, isTrue);

    await cubit.refresh();
    expect(cubit.state.stale, isFalse);
  });
}
