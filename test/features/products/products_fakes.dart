import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:controla_fluxo_3d/core/decimal.dart';
import 'package:controla_fluxo_3d/core/decimal_math.dart';
import 'package:controla_fluxo_3d/core/errors/app_error.dart';
import 'package:controla_fluxo_3d/core/page_result.dart';
import 'package:controla_fluxo_3d/core/records.dart';
import 'package:controla_fluxo_3d/features/products/domain/category.dart';
import 'package:controla_fluxo_3d/features/products/domain/category_repository.dart';
import 'package:controla_fluxo_3d/features/products/domain/photo.dart';
import 'package:controla_fluxo_3d/features/products/domain/product.dart';
import 'package:controla_fluxo_3d/features/products/domain/product_from.dart';
import 'package:controla_fluxo_3d/features/products/domain/product_repository.dart';
import 'package:controla_fluxo_3d/features/simulations/domain/simulation.dart';

/// Os três grupos com outros dados de registro.
Product withInfo(ProductSeed from, RecordInfo info, {CategoryRef? category}) =>
    Product(
      info: info,
      name: from.name,
      sku: from.sku,
      description: from.description,
      notes: from.notes,
      category: category ?? from.category,
      isActive: from.isActive,
      simulation: from.simulation,
      photoId: from.photoId,
      costOrigin: from.costOrigin,
      unitCost: from.unitCost,
      salePrice: from.salePrice,
      suggestedPrice: from.suggestedPrice,
      fees: from.fees,
      technical: from.technical,
      costing: from.costing,
    );

final class FakeProducts implements ProductRepository {
  FakeProducts(this.changes);

  final RecordChanges changes;
  final items = <String, Product>{};
  final queries = <ListQuery<ProductFilters>>[];
  AppError? failRead;
  AppError? failWrite;
  final history = <CostChange>[];

  /// Produtos com venda: a exclusão é recusada.
  final sold = <String>{};
  var _next = 0;

  String add(ProductSeed seed, {String? createdAt}) {
    _next++;
    final id = '00000000-0000-4000-8000-${'$_next'.padLeft(12, '0')}';
    items[id] = withInfo(
      seed,
      RecordInfo(
        id: id,
        version: 1,
        createdAt:
            createdAt ??
            '2026-12-${'${_next % 28 + 1}'.padLeft(2, '0')}T12:00:00+00:00',
        updatedAt: '2026-12-24T12:00:00+00:00',
        createdBy: 'Ana',
        updatedBy: 'Ana',
      ),
    );
    return id;
  }

  void _read() {
    if (failRead case final error?) throw error;
  }

  @override
  Future<PageResult<ProductSummary>> list(
    ListQuery<ProductFilters> query,
  ) async {
    queries.add(query);
    _read();
    final filters = query.filters;
    final term = query.search.toLowerCase();
    final found = [
      for (final item in items.values)
        if ((term.isEmpty ||
                item.name.toLowerCase().contains(term) ||
                (item.sku?.toLowerCase().contains(term) ?? false)) &&
            (filters.status == null ||
                item.isActive == (filters.status == ProductStatus.active)) &&
            (filters.category == null ||
                item.category?.id == filters.category!.id))
          item,
    ];
    found.sort(
      (a, b) => switch (filters.sort) {
        ProductSort.newest => b.info.createdAt.compareTo(a.info.createdAt),
        ProductSort.name => a.name.compareTo(b.name),
        ProductSort.costAsc => compareDecimals(a.unitCost, b.unitCost),
        ProductSort.priceDesc => compareDecimals(b.salePrice, a.salePrice),
      },
    );
    return PageResult([
      for (final item
          in found.skip((query.page - 1) * query.size).take(query.size))
        ProductSummary(
          id: item.info.id,
          name: item.name,
          sku: item.sku,
          categoryName: item.category?.name,
          isActive: item.isActive,
          photoId: item.photoId,
          createdAt: item.info.createdAt,
          unitCost: item.unitCost,
          salePrice: item.salePrice,
          fees: item.fees,
        ),
    ], found.length);
  }

  @override
  Future<Product> find(String id) async {
    _read();
    return items[id] ?? (throw const AppError(AppErrorCode.notFound));
  }

  @override
  Future<PageResult<CostChange>> costHistory(String id, int page) async {
    _read();
    return PageResult(
      history.skip((page - 1) * 20).take(20).toList(),
      history.length,
    );
  }

  @override
  Future<List<OriginatedProduct>> originatedFrom(String simulationId) async {
    if (failRead case final error?) throw error;
    return [
      for (final item in items.values)
        if (item.simulation?.id == simulationId)
          (id: item.info.id, name: item.name, isActive: item.isActive),
    ];
  }

  final created = <ProductInput>[];
  final updated = <ProductInput>[];

  /// Como o banco: o SKU não se repete, sem diferença de caixa.
  void _unique(ProductInput input, [String? own]) {
    if (failWrite case final error?) throw error;
    final sku = input.details.sku?.toLowerCase();
    final taken = items.values.any(
      (item) => item.info.id != own && item.sku?.toLowerCase() == sku,
    );
    if (sku != null && taken) throw const AppError(AppErrorCode.duplicate);
  }

  ProductSeed _seed(ProductInput input) => ProductSeed(
    name: input.details.name,
    sku: input.details.sku,
    description: input.details.description,
    notes: input.details.notes,
    category: input.details.categoryId == null
        ? null
        : (id: input.details.categoryId!, name: 'Categoria'),
    isActive: input.details.isActive,
    photoId: input.details.photoId,
    costOrigin: input.costOrigin,
    unitCost: input.unitCost,
    salePrice: input.details.salePrice,
    suggestedPrice: input.suggestedPrice,
    fees: input.fees,
    technical: input.technical,
    costing: input.costing,
  );

  @override
  Future<String> create(ProductInput input) async {
    _unique(input);
    created.add(input);
    final id = add(_seed(input));
    changes.publish('product', id);
    return id;
  }

  /// A simulação de origem, como o banco a lê.
  late Future<Simulation> Function(String id) sourceOf;

  /// O que o banco faz: confere a versão, copia o retrato e aprova.
  late Future<void> Function(Simulation source) approve;

  @override
  Future<String> createFromSimulation(
    RecordTarget source,
    ProductDetails details,
  ) async {
    if (failWrite case final error?) throw error;
    final simulation = await sourceOf(source.id);
    if (simulation.info.version != source.version) {
      throw const AppError(AppErrorCode.conflict);
    }
    final seed = productFromSimulation(simulation);
    final id = add(
      ProductSeed(
        name: details.name,
        sku: details.sku,
        description: details.description,
        notes: details.notes,
        isActive: details.isActive,
        simulation: seed.simulation,
        costOrigin: seed.costOrigin,
        unitCost: seed.unitCost,
        salePrice: details.salePrice,
        suggestedPrice: seed.suggestedPrice,
        fees: seed.fees,
        technical: seed.technical,
        costing: seed.costing,
      ),
    );
    await approve(simulation);
    changes.publish('product', id);
    return id;
  }

  @override
  Future<String> update(RecordTarget target, ProductInput input) async {
    _unique(input, target.id);
    _open(target);
    updated.add(input);
    save(target.id, _seed(input));
    return target.id;
  }

  final recalculated = <({CostingSnapshot costing, Decimal? salePrice})>[];
  final costs = <Decimal>[];

  @override
  Future<String> recalculate(
    RecordTarget target,
    CostingSnapshot costing,
    Decimal? salePrice,
  ) async {
    _open(target);
    recalculated.add((costing: costing, salePrice: salePrice));
    changes.publish('product', target.id);
    return target.id;
  }

  @override
  Future<String> setCost(RecordTarget target, Decimal unitCost) async {
    _open(target);
    costs.add(unitCost);
    changes.publish('product', target.id);
    return target.id;
  }

  /// Zero linhas: conflito ou excluído.
  Product _open(RecordTarget target) {
    if (failWrite case final error?) throw error;
    final found = items[target.id];
    if (found == null) throw const AppError(AppErrorCode.notFound);
    if (found.info.version != target.version) {
      throw const AppError(AppErrorCode.conflict);
    }
    return found;
  }

  /// A versão seguinte com outros dados, como o banco.
  void save(String id, ProductSeed seed) {
    final old = items[id]!.info;
    items[id] = withInfo(
      seed,
      RecordInfo(
        id: id,
        version: old.version + 1,
        createdAt: old.createdAt,
        updatedAt: '2026-12-29T12:00:00+00:00',
        createdBy: old.createdBy,
        updatedBy: 'Bia',
      ),
    );
    changes.publish('product', id);
  }

  @override
  Future<void> setActive(RecordTarget target, {required bool isActive}) async {
    final found = _open(target);
    save(
      target.id,
      ProductSeed(
        name: found.name,
        sku: found.sku,
        description: found.description,
        notes: found.notes,
        category: found.category,
        isActive: isActive,
        simulation: found.simulation,
        photoId: found.photoId,
        costOrigin: found.costOrigin,
        unitCost: found.unitCost,
        salePrice: found.salePrice,
        suggestedPrice: found.suggestedPrice,
        fees: found.fees,
        technical: found.technical,
        costing: found.costing,
      ),
    );
  }

  @override
  Future<void> remove(String id) async {
    if (failWrite case final error?) throw error;
    if (sold.contains(id)) throw const AppError(AppErrorCode.inUse);
    if (items.remove(id) == null) throw const AppError(AppErrorCode.notFound);
    changes.publish('product', id);
  }
}

final class FakeCategories implements CategoryRepository {
  FakeCategories(this.changes);

  final RecordChanges changes;
  final items = <Category>[];
  AppError? failRead;
  AppError? failWrite;
  var _next = 0;

  @override
  Future<List<Category>> list() async {
    if (failRead case final error?) throw error;
    return List.of(items)..sort((a, b) => a.name.compareTo(b.name));
  }

  void _unique(String name, [String? own]) {
    if (failWrite case final error?) throw error;
    final lower = name.toLowerCase();
    if (items.any((c) => c.id != own && c.name.toLowerCase() == lower)) {
      throw const AppError(AppErrorCode.duplicate);
    }
  }

  String add(String name, {int productCount = 0}) {
    final id = 'c${++_next}';
    items.add((id: id, name: name, version: 1, productCount: productCount));
    return id;
  }

  @override
  Future<String> create(String name) async {
    _unique(name);
    final id = add(name);
    changes.publish('productCategory', id);
    return id;
  }

  @override
  Future<void> rename(RecordTarget target, String name) async {
    _unique(name, target.id);
    final index = items.indexWhere((c) => c.id == target.id);
    if (index < 0) throw const AppError(AppErrorCode.notFound);
    final old = items[index];
    if (old.version != target.version) {
      throw const AppError(AppErrorCode.conflict);
    }
    items[index] = (
      id: old.id,
      name: name,
      version: old.version + 1,
      productCount: old.productCount,
    );
    changes.publish('productCategory', target.id);
  }

  @override
  Future<void> remove(String id) async {
    if (failWrite case final error?) throw error;
    items.removeWhere((c) => c.id == id);
    changes.publish('productCategory', id);
  }
}

/// Um PNG de 1 ponto.
final onePixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGA'
  'WjR9awAAAABJRU5ErkJggg==',
);

class FakePhotos implements PhotoRepository {
  /// Os pedidos, como `id/tamanho.jpg`.
  final requests = <String>[];
  final failing = <String>{};
  Uint8List bytes = onePixel;

  /// Segura as respostas até ser completado.
  Completer<void>? gate;

  final removed = <String>[];
  final uploaded = <String, PreparedPhoto>{};
  AppError? failUpload;

  @override
  Future<void> upload(String photoId, PreparedPhoto photo) async {
    if (failUpload case final error?) throw error;
    uploaded[photoId] = photo;
  }

  @override
  Future<void> remove(String photoId) async {
    removed.add(photoId);
    if (failing.contains(photoId)) {
      throw const AppError(AppErrorCode.unavailable);
    }
  }

  @override
  Future<Uint8List> download(String photoId, PhotoSize size) async {
    requests.add(photoPath(photoId, size));
    await gate?.future;
    if (failing.contains(photoId)) {
      throw const AppError(AppErrorCode.unavailable);
    }
    return bytes;
  }
}

final class FakePhotoSource implements PhotoSource {
  final picked = <PhotoOrigin>[];
  bool cameraDenied = false;
  Uint8List? bytes = onePixel;

  @override
  Future<Uint8List?> pick(PhotoOrigin origin) async {
    picked.add(origin);
    if (cameraDenied && origin == PhotoOrigin.camera) {
      throw const CameraDenied();
    }
    return bytes;
  }

  @override
  Future<void> discardLost() async {}
}

/// Devolve a própria imagem; o codec de verdade tem teste próprio.
final class FakeCodec implements PhotoCodec {
  final crops = <PhotoCrop?>[];
  bool unreadable = false;

  /// Segura o preparo até ser completado.
  Completer<void>? gate;

  @override
  Future<PreparedPhoto> prepare(Uint8List bytes, {PhotoCrop? crop}) async {
    crops.add(crop);
    await gate?.future;
    if (unreadable) throw const UnreadablePhoto();
    return (thumb: bytes, full: bytes, width: 400, height: 300);
  }
}
