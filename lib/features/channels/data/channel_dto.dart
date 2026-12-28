// Linha do banco <-> entidade e colunas. Decimais como texto.
import '../../../core/decimal.dart';
import '../../../infrastructure/supabase/record_access.dart';
import '../domain/channel.dart';

const _bases = {
  FixedFeeBasis.perUnit: 'per_unit',
  FixedFeeBasis.perOrder: 'per_order',
};

Decimal? _decimal(Object? text) =>
    text == null ? null : Decimal(text as String);

FixedFeeBasis? _basis(Object? text) =>
    text == null ? null : _bases.entries.firstWhere((e) => e.value == text).key;

ChannelSummary toChannelSummary(Map<String, dynamic> row) => ChannelSummary(
  id: row['id'] as String,
  name: row['name'] as String,
  commission: _decimal(row['commission_percent']),
  tax: _decimal(row['tax_percent']),
  fixedFee: _decimal(row['fixed_fee']),
  fixedFeeBasis: _basis(row['fixed_fee_basis']),
  targetMargin: _decimal(row['target_margin_percent']),
  packagingCost: _decimal(row['packaging_cost']),
  isConfigured: row['is_configured'] as bool,
  isDefault: row['is_default'] as bool,
  isArchived: row['is_archived'] as bool,
);

Channel toChannel(Map<String, dynamic> row) {
  final summary = toChannelSummary(row);
  return Channel(
    info: recordInfo(row),
    id: summary.id,
    name: summary.name,
    commission: summary.commission,
    tax: summary.tax,
    fixedFee: summary.fixedFee,
    fixedFeeBasis: summary.fixedFeeBasis,
    targetMargin: summary.targetMargin,
    packagingCost: summary.packagingCost,
    notes: row['notes'] as String?,
    isConfigured: summary.isConfigured,
    isDefault: summary.isDefault,
    isArchived: summary.isArchived,
  );
}

/// Colunas do formulário. `is_configured` é gerada e não vai.
Map<String, Object?> channelValues(ChannelInput input) => {
  'name': input.name,
  'commission_percent': input.commission.value,
  'tax_percent': input.tax.value,
  'fixed_fee': input.fixedFee.value,
  'fixed_fee_basis': _bases[input.fixedFeeBasis],
  'target_margin_percent': input.targetMargin.value,
  'packaging_cost': input.packagingCost.value,
  'notes': input.notes,
};
