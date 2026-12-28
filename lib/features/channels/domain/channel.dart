import '../../../core/decimal.dart';
import '../../../core/page_result.dart';
import '../../../core/records.dart';

/// Como a taxa fixa é cobrada.
enum FixedFeeBasis { perUnit, perOrder }

/// Linha da lista. Valores nulos só existem em canal não configurado.
final class ChannelSummary {
  const ChannelSummary({
    required this.id,
    required this.name,
    required this.isConfigured,
    required this.isDefault,
    required this.isArchived,
    this.commission,
    this.tax,
    this.fixedFee,
    this.fixedFeeBasis,
    this.targetMargin,
    this.packagingCost,
  });

  final String id;
  final String name;

  /// Percentuais, como `14.00`.
  final Decimal? commission;
  final Decimal? tax;
  final Decimal? fixedFee;
  final FixedFeeBasis? fixedFeeBasis;
  final Decimal? targetMargin;

  /// Embalagem por peça.
  final Decimal? packagingCost;

  /// Gerado pelo banco: salvar o canal o configura, mesmo com zeros.
  final bool isConfigured;
  final bool isDefault;
  final bool isArchived;
}

final class Channel extends ChannelSummary {
  const Channel({
    required this.info,
    required super.id,
    required super.name,
    required super.isConfigured,
    required super.isDefault,
    required super.isArchived,
    super.commission,
    super.tax,
    super.fixedFee,
    super.fixedFeeBasis,
    super.targetMargin,
    super.packagingCost,
    this.notes,
  });

  final RecordInfo info;
  final String? notes;
}

/// Tudo é enviado: o que vai nulo fica vazio.
typedef ChannelInput = ({
  String name,
  Decimal commission,
  Decimal tax,
  Decimal fixedFee,
  FixedFeeBasis? fixedFeeBasis,
  Decimal targetMargin,
  Decimal packagingCost,
  String? notes,
});

/// Quantos não estão arquivados e, deles, quantos não estão configurados.
typedef ChannelCounts = ({int active, int notConfigured});

enum ChannelStatus { active, archived, all }

final class ChannelFilters implements ListFilters {
  const ChannelFilters({this.status = ChannelStatus.active});

  final ChannelStatus status;

  @override
  int get activeCount => status == ChannelStatus.active ? 0 : 1;

  @override
  String get summary => switch (status) {
    ChannelStatus.active => '',
    ChannelStatus.archived => 'arquivados',
    ChannelStatus.all => 'ativos e arquivados',
  };

  @override
  bool operator ==(Object other) =>
      other is ChannelFilters && other.status == status;

  @override
  int get hashCode => status.hashCode;
}
