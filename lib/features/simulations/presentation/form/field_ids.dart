/// Nome de cada campo, o mesmo das mensagens, e a seção onde ele está.
library;

import 'simulation_form_cubit.dart';

/// `null`: o campo fica na folha do resultado.
SimulationSection? sectionOfField(String field) {
  if (field.startsWith('materials.')) return SimulationSection.print;
  return switch (field) {
    'name' || 'description' || 'notes' => SimulationSection.piece,
    'printerId' || 'printTime' || 'pieces' => SimulationSection.print,
    'averagePower' => SimulationSection.energy,
    'preparation' ||
    'finishing' ||
    'assembly' ||
    'failureRate' ||
    'packaging' ||
    'extraCosts' ||
    'extraCostsDescription' => SimulationSection.work,
    'channelId' ||
    'commission' ||
    'tax' ||
    'fixedFee' ||
    'fixedFeeBasis' ||
    'unitsPerOrder' => SimulationSection.channel,
    _ => null,
  };
}
