import 'package:controla_fluxo_3d/app/areas.dart';
import 'package:controla_fluxo_3d/app/default_printer_pending.dart';
import 'package:controla_fluxo_3d/features/materials/presentation/materials_area.dart';
import 'package:controla_fluxo_3d/features/printers/presentation/printers_area.dart';
import 'package:controla_fluxo_3d/features/settings/presentation/settings_area.dart';
import 'package:controla_fluxo_3d/features/simulations/presentation/simulations_area.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_app.dart';
import '../auth/auth_fakes.dart';
import '../channels/channels_fakes.dart';
import '../materials/materials_fakes.dart';
import '../printers/printers_fakes.dart';
import '../settings/settings_fakes.dart';
import 'simulations_fakes.dart';

/// Os cadastros em memória sobre o mesmo aviso de mudança.
class SimulationWorld {
  SimulationWorld(this.h);

  final SessionHarness h;
  final materials = FakeMaterials();
  late final printers = FakePrinters(materials);
  late final channels = FakeChannels(materials.changes);
  late final settings = FakeSettings(materials.changes);
  late final simulations = FakeSimulations(materials.changes);

  SimulationsDeps get deps => (
    simulations: simulations,
    printers: printers,
    types: materials.typeRepository,
    rolls: materials.rollRepository,
    channels: channels,
    settings: settings,
    changes: materials.changes,
    forms: h.forms,
  );
}

/// As quatro áreas reais, para os atalhos terem destino.
List<AppArea> allAreas(SimulationWorld world) => [
  simulationsArea(world.deps),
  printersArea((
    printers: world.printers,
    types: world.materials.typeRepository,
    settings: world.settings,
    changes: world.materials.changes,
    forms: world.h.forms,
  )),
  materialsArea((
    types: world.materials.typeRepository,
    rolls: world.materials.rollRepository,
    changes: world.materials.changes,
    forms: world.h.forms,
  )),
  settingsArea((
    settings: world.settings,
    channels: world.channels,
    changes: world.materials.changes,
    forms: world.h.forms,
    defaultPrinter: defaultPrinterPending(world.printers),
  )),
];

/// O aplicativo aberto na aba Simulações.
Future<GoRouter> openSimulations(WidgetTester tester, SimulationWorld world) =>
    pumpApp(tester, world.h, areas: allAreas(world));
