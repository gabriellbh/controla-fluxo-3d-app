import '../../../core/decimal.dart';
import '../../channels/domain/channel.dart';
import '../../pricing/domain/pricing.dart';
import 'saved_values.dart';
import 'simulate.dart';
import 'simulation.dart';

typedef ChannelComparison = ({
  ChannelSummary channel,
  bool isSelected,
  Decimal unitCost,
  PriceQuote quote,
});

/// [unconfigured] conta os canais que ficaram de fora (RN-008-14).
typedef ChannelComparisons = ({List<ChannelComparison> rows, int unconfigured});

/// O que passa a valer ao trocar de canal: taxas e margem voltam à sugestão
/// (RN-008-08). Voltar ao canal salvo traz os ajustes dele (RN-009-03).
SimulationDraft withChannel(
  SimulationDraft draft,
  String channelId, [
  SavedValues? saved,
]) {
  final adjustments = saved?.channel.id == channelId
      ? saved!.channel.adjustments
      : null;
  return SimulationDraft(
    printerId: draft.printerId,
    pieces: draft.pieces,
    printMinutes: draft.printMinutes,
    materials: draft.materials,
    averagePower: draft.averagePower,
    preparationMinutes: draft.preparationMinutes,
    finishingMinutes: draft.finishingMinutes,
    assemblyMinutes: draft.assemblyMinutes,
    failureRate: draft.failureRate,
    packaging: draft.packaging,
    extraCosts: draft.extraCosts,
    channelId: channelId,
    commission: adjustments?.commission,
    tax: adjustments?.tax,
    fixedFee: adjustments?.fixedFee,
    fixedFeeBasis: adjustments?.fixedFeeBasis,
    margin: adjustments?.margin,
    unitsPerOrder: draft.unitsPerOrder,
    priceMode: draft.priceMode,
    markup: draft.markup,
  );
}

const _accented = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
const _plain = 'aaaaaeeeeiiiiooooouuuucn';

/// Ordem alfabética sem distinguir acento nem caixa.
String _sortKey(String name) => name.toLowerCase().replaceAllMapped(
  RegExp('[$_accented]'),
  (match) => _plain[_accented.indexOf(match[0]!)],
);

/// A mesma impressão em cada canal.
ChannelComparisons compareChannels(
  SimulationDraft draft,
  SimulationSources sources, [
  SavedValues? saved,
]) {
  bool isSelected(ChannelSummary channel) => channel.id == draft.channelId;
  final shown = [
    for (final channel in sources.channels)
      if (channel.isConfigured || isSelected(channel)) channel,
  ];

  final rows = <ChannelComparison>[];
  for (final channel in shown) {
    final selected = isSelected(channel);
    final result = simulate(
      selected ? draft : withChannel(draft, channel.id, saved),
      sources,
    );
    final cost = result.cost;
    final quote = result.quote;
    if (cost == null || quote == null) continue;
    rows.add((
      channel: channel,
      isSelected: selected,
      unitCost: cost.unitCost,
      quote: quote,
    ));
  }
  rows.sort((a, b) {
    if (a.isSelected != b.isSelected) return a.isSelected ? -1 : 1;
    return _sortKey(a.channel.name).compareTo(_sortKey(b.channel.name));
  });

  return (rows: rows, unconfigured: sources.channels.length - shown.length);
}
