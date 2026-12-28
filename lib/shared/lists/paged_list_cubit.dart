import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/app_error.dart';
import '../../core/page_result.dart';
import '../../core/records.dart';

/// Filtros de uma lista. A ordenação pode vir junto, sem contar como ativa.
abstract interface class ListFilters {
  int get activeCount;

  /// Como "Aprovada, na Shopee".
  String get summary;
}

typedef ListQuery<F> = ({int page, int size, String search, F filters});

typedef PageLoader<T, F> = Future<PageResult<T>> Function(ListQuery<F> query);

enum ListStatus { loading, ready, refreshing, failed }

enum MoreStatus { idle, loading, failed }

final class PagedListState<T, F extends ListFilters> {
  const PagedListState({
    required this.filters,
    this.items = const [],
    this.total = 0,
    this.search = '',
    this.status = ListStatus.loading,
    this.moreStatus = MoreStatus.idle,
    this.error,
    this.hasMore = false,
    this.stale = false,
  });

  final List<T> items;
  final int total;
  final F filters;
  final String search;
  final ListStatus status;
  final MoreStatus moreStatus;
  final AppErrorCode? error;
  final bool hasMore;

  /// Houve mudança, mas a lista é longa demais para reler sozinha.
  final bool stale;

  bool get isFiltered => filters.activeCount > 0 || search.isNotEmpty;

  PagedListState<T, F> copyWith({
    List<T>? items,
    int? total,
    F? filters,
    String? search,
    ListStatus? status,
    MoreStatus? moreStatus,
    AppErrorCode? error,
    bool? hasMore,
    bool? stale,
  }) => PagedListState(
    items: items ?? this.items,
    total: total ?? this.total,
    filters: filters ?? this.filters,
    search: search ?? this.search,
    status: status ?? this.status,
    moreStatus: moreStatus ?? this.moreStatus,
    error: error,
    hasMore: hasMore ?? this.hasMore,
    stale: stale ?? this.stale,
  );
}

/// Lista paginada com busca e filtros no banco (RF-M003-10 a 14).
class PagedListCubit<T, F extends ListFilters>
    extends Cubit<PagedListState<T, F>> {
  PagedListCubit({
    required this._load,
    required this._idOf,
    required F filters,
    RecordChanges? changes,
    String? entity,
  }) : _initialFilters = filters,
       super(PagedListState(filters: filters)) {
    if (changes != null && entity != null) {
      _changes = changes.of(entity).listen((_) => unawaited(_reloadLoaded()));
    }
  }

  static const _searchDelay = Duration(milliseconds: 400);

  /// Até aqui, a releitura é um pedido só.
  static const _reloadLimit = 100;

  final PageLoader<T, F> _load;
  final String Function(T item) _idOf;
  final F _initialFilters;
  StreamSubscription<RecordChange>? _changes;
  Timer? _typing;

  /// Resposta de pedido antigo é descartada (RF-M003-12).
  int _request = 0;
  int _pages = 0;

  /// Primeira carga, e nova tentativa depois de erro.
  Future<void> load() => _fromStart(
    state.copyWith(items: [], total: 0, status: ListStatus.loading),
  );

  /// Puxar para atualizar: os itens continuam visíveis.
  Future<void> refresh() => _fromStart(
    state.copyWith(
      status: state.items.isEmpty ? ListStatus.loading : ListStatus.refreshing,
    ),
  );

  void search(String text) {
    _typing?.cancel();
    _typing = Timer(_searchDelay, () {
      final search = text.trim();
      if (search == state.search) return;
      emit(state.copyWith(search: search));
      unawaited(load());
    });
  }

  Future<void> applyFilters(F filters) {
    emit(state.copyWith(filters: filters));
    return load();
  }

  Future<void> clearFilters() {
    _typing?.cancel();
    emit(state.copyWith(filters: _initialFilters, search: ''));
    return load();
  }

  Future<void> loadMore() async {
    if (!state.hasMore ||
        state.moreStatus == MoreStatus.loading ||
        state.status != ListStatus.ready) {
      return;
    }
    final request = _request;
    emit(state.copyWith(moreStatus: MoreStatus.loading));
    try {
      final result = await _load(_query(page: _pages + 1));
      if (isClosed || request != _request) return;
      _pages++;
      _show(result, [...state.items, ...result.items]);
    } on ReadCancelled {
      return;
    } on Object catch (cause) {
      if (isClosed || request != _request) return;
      emit(state.copyWith(moreStatus: MoreStatus.failed, error: _code(cause)));
    }
  }

  ListQuery<F> _query({required int page, int size = pageSize}) =>
      (page: page, size: size, search: state.search, filters: state.filters);

  Future<void> _fromStart(PagedListState<T, F> before) async {
    final request = ++_request;
    emit(before.copyWith(moreStatus: MoreStatus.idle, stale: false));
    try {
      final result = await _load(_query(page: 1));
      if (isClosed || request != _request) return;
      _pages = 1;
      _show(result, result.items);
    } on ReadCancelled {
      return;
    } on Object catch (cause) {
      if (isClosed || request != _request) return;
      emit(state.copyWith(status: ListStatus.failed, error: _code(cause)));
    }
  }

  /// Relê em segundo plano até o ponto carregado, para manter a rolagem. Se
  /// falhar, a lista fica como está.
  Future<void> _reloadLoaded() async {
    final size = (_pages == 0 ? 1 : _pages) * pageSize;
    if (size > _reloadLimit) return emit(state.copyWith(stale: true));
    final request = ++_request;
    emit(state.copyWith(moreStatus: MoreStatus.idle));
    try {
      final result = await _load(_query(page: 1, size: size));
      if (isClosed || request != _request) return;
      if (_pages == 0) _pages = 1;
      _show(result, result.items);
    } on Object catch (cause) {
      if (isClosed || request != _request) return;
      // Uma carga em andamento foi substituída por esta: não pode ficar presa.
      if (state.status != ListStatus.ready) {
        emit(state.copyWith(status: ListStatus.failed, error: _code(cause)));
      }
    }
  }

  void _show(PageResult<T> result, List<T> items) {
    final seen = <String>{};
    emit(
      state.copyWith(
        items: [
          for (final item in items)
            if (seen.add(_idOf(item))) item,
        ],
        total: result.total,
        status: ListStatus.ready,
        moreStatus: MoreStatus.idle,
        // Pelo total e pela página vazia, não pela quantidade na tela.
        hasMore: result.items.isNotEmpty && _pages * pageSize < result.total,
      ),
    );
  }

  AppErrorCode _code(Object cause) =>
      cause is AppError ? cause.code : AppErrorCode.unknown;

  @override
  Future<void> close() async {
    _typing?.cancel();
    await _changes?.cancel();
    return super.close();
  }
}
