// Linha do banco <-> entidade. Os decimais chegam e saem como texto.
import '../../../core/decimal.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/roll.dart';
import 'material_type_dto.dart';

RollCost _cost(Map<String, dynamic> row) => (
  netWeight: Decimal(row['net_weight_g'] as String),
  purchasePrice: Decimal(row['purchase_price'] as String),
  shippingCost: Decimal(row['shipping_cost'] as String),
);

RollSummary toRollSummary(Map<String, dynamic> row) => RollSummary(
  id: row['id'] as String,
  materialName: (row['type'] as Map)['name'] as String,
  cost: _cost(row),
  createdAt: row['created_at'] as String,
  isArchived: row['is_archived'] as bool,
  brand: row['brand'] as String?,
  color: row['color'] as String?,
  purchaseDate: row['purchase_date'] as String?,
);

RollOption toRollOption(Map<String, dynamic> row) => RollOption(
  id: row['id'] as String,
  materialTypeId: row['material_type_id'] as String,
  materialName: (row['type'] as Map)['name'] as String,
  cost: _cost(row),
  brand: row['brand'] as String?,
  color: row['color'] as String?,
  purchaseDate: row['purchase_date'] as String?,
);

Roll toRoll(Map<String, dynamic> row) {
  final type = row['type'] as Map;
  return Roll(
    info: recordInfo(row),
    material: (
      id: type['id'] as String,
      name: type['name'] as String,
      version: type['version'] as int,
      defaultCostPerKg: readDecimal(type['default_cost_per_kg']),
    ),
    cost: _cost(row),
    isArchived: row['is_archived'] as bool,
    brand: row['brand'] as String?,
    color: row['color'] as String?,
    purchaseDate: row['purchase_date'] as String?,
    notes: row['notes'] as String?,
  );
}

Map<String, Object?> rollValues(RollInput input) => {
  'material_type_id': input.materialTypeId,
  'brand': input.brand,
  'color': input.color,
  'net_weight_g': input.netWeight.value,
  'purchase_price': input.purchasePrice.value,
  'shipping_cost': input.shippingCost.value,
  'purchase_date': input.purchaseDate,
  'notes': input.notes,
};
