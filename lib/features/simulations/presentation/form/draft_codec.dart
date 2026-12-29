/// O rascunho em JSON: o que foi **digitado e escolhido**, nunca sugestão nem
/// resultado (RN-M008-06).
library;

import '../../../channels/domain/channel.dart';
import '../../../pricing/domain/pricing.dart';
import '../../domain/simulation.dart';
import 'simulation_form_cubit.dart';
import 'simulation_values.dart';

/// Versão desconhecida é descartada.
const draftVersion = 1;

typedef StoredDraft = ({
  SimulationValues values,
  Set<SimulationSection> openSections,
  DateTime savedAt,

  /// Materiais e tempo, para a folha de retomada não depender de rede.
  String summary,
});

Map<String, Object?> encodeDraft(StoredDraft draft) {
  final v = draft.values;
  Map<String, Object?> time(DurationValues value) => {
    'hours': value.hours,
    'minutes': value.minutes,
  };
  Map<String, Object?>? adjusted(Adjustment<String>? value) =>
      value == null ? null : {'value': value.value};
  return {
    'version': draftVersion,
    'savedAt': draft.savedAt.toUtc().toIso8601String(),
    'summary': draft.summary,
    'openSections': [for (final section in draft.openSections) section.name],
    'values': {
      'name': v.name,
      'description': v.description,
      'notes': v.notes,
      'printerId': v.printerId,
      'pieces': v.pieces,
      'printTime': time(v.printTime),
      'materials': [
        for (final line in v.materials)
          {
            'materialTypeId': line.materialTypeId,
            'rollId': line.rollId,
            'weight': line.weight,
          },
      ],
      'averagePower': adjusted(v.averagePower),
      'preparation': time(v.preparation),
      'finishing': time(v.finishing),
      'assembly': time(v.assembly),
      'failureRate': adjusted(v.failureRate),
      'packaging': adjusted(v.packaging),
      'extraCosts': v.extraCosts,
      'extraCostsDescription': v.extraCostsDescription,
      'channelId': v.channelId,
      'commission': adjusted(v.commission),
      'tax': adjusted(v.tax),
      'fixedFee': adjusted(v.fixedFee),
      'fixedFeeBasis': v.fixedFeeBasis == null
          ? null
          : {'value': v.fixedFeeBasis!.value?.name},
      'unitsPerOrder': v.unitsPerOrder,
      'priceMode': v.priceMode.name,
      'margin': adjusted(v.margin),
      'markup': v.markup,
    },
  };
}

/// `null`: versão desconhecida ou conteúdo que não se entende.
StoredDraft? decodeDraft(Map<String, Object?> data) {
  if (data['version'] != draftVersion) return null;
  try {
    final v = data['values']! as Map<String, Object?>;
    String text(String key) => v[key]! as String;
    DurationValues time(String key) {
      final value = v[key]! as Map<String, Object?>;
      return (
        hours: value['hours']! as String,
        minutes: value['minutes']! as String,
      );
    }

    Adjustment<String>? adjusted(String key) => switch (v[key]) {
      final Map<String, Object?> value => Adjustment(value['value'] as String?),
      _ => null,
    };

    return (
      values: SimulationValues(
        name: text('name'),
        description: text('description'),
        notes: text('notes'),
        printerId: v['printerId'] as String?,
        pieces: text('pieces'),
        printTime: time('printTime'),
        materials: [
          for (final line in v['materials']! as List<Object?>)
            (
              // Só a simulação nova tem rascunho (RN-M009-02).
              savedLine: null,
              materialTypeId:
                  (line! as Map<String, Object?>)['materialTypeId'] as String?,
              rollId: (line as Map<String, Object?>)['rollId'] as String?,
              weight: (line)['weight']! as String,
            ),
        ],
        averagePower: adjusted('averagePower'),
        preparation: time('preparation'),
        finishing: time('finishing'),
        assembly: time('assembly'),
        failureRate: adjusted('failureRate'),
        packaging: adjusted('packaging'),
        extraCosts: text('extraCosts'),
        extraCostsDescription: text('extraCostsDescription'),
        channelId: v['channelId'] as String?,
        commission: adjusted('commission'),
        tax: adjusted('tax'),
        fixedFee: adjusted('fixedFee'),
        fixedFeeBasis: switch (v['fixedFeeBasis']) {
          final Map<String, Object?> value => Adjustment(
            switch (value['value']) {
              final String name => FixedFeeBasis.values.byName(name),
              _ => null,
            },
          ),
          _ => null,
        },
        unitsPerOrder: text('unitsPerOrder'),
        priceMode: PriceMode.values.byName(text('priceMode')),
        margin: adjusted('margin'),
        markup: text('markup'),
      ),
      openSections: {
        for (final name in data['openSections']! as List<Object?>)
          SimulationSection.values.byName(name! as String),
      },
      savedAt: DateTime.parse(data['savedAt']! as String),
      summary: data['summary']! as String,
    );
  } on Object {
    return null;
  }
}
