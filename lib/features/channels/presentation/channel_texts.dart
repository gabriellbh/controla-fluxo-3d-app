import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import '../domain/channel.dart';

const fixedFeeBasisLabels = {
  FixedFeeBasis.perUnit: 'Por unidade',
  FixedFeeBasis.perOrder: 'Por pedido',
};

bool isZero(Decimal? value) =>
    value != null && compareDecimals(value, Decimal('0')) == 0;

/// Comissão, imposto e taxa fixa em zero.
bool hasNoFees(ChannelSummary channel) =>
    isZero(channel.commission) &&
    isZero(channel.tax) &&
    isZero(channel.fixedFee);
