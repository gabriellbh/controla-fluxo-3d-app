/// As taxas atuais do canal e o que difere das salvas no produto (RN-010-07).
library;

import '../../../core/decimal.dart';
import '../../../core/decimal_math.dart';
import '../../channels/domain/channel.dart';
import 'product.dart';

/// O canal escolhido é sempre um configurado: os valores existem.
ProductFees feesOf(ChannelSummary channel, int? unitsPerOrder) => (
  channelId: channel.id,
  channelName: channel.name,
  commission: channel.commission!,
  tax: channel.tax!,
  fixedFee: channel.fixedFee!,
  fixedFeeBasis: channel.fixedFeeBasis,
  unitsPerOrder: channel.fixedFeeBasis == .perOrder ? unitsPerOrder : null,
);

bool feesChanged(ProductFees saved, ChannelSummary channel) {
  final commission = channel.commission;
  final tax = channel.tax;
  final fixedFee = channel.fixedFee;
  if (commission == null || tax == null || fixedFee == null) return false;
  bool differs(Decimal a, Decimal b) => compareDecimals(a, b) != 0;
  final zero = Decimal('0');
  // Sem taxa dos dois lados, a forma de cobrança não entra na conta.
  final charges = differs(saved.fixedFee, zero) || differs(fixedFee, zero);
  return differs(saved.commission, commission) ||
      differs(saved.tax, tax) ||
      differs(saved.fixedFee, fixedFee) ||
      (charges && saved.fixedFeeBasis != channel.fixedFeeBasis);
}
