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

/// O aplicativo aberto na aba Simulações.
Future<GoRouter> openSimulations(WidgetTester tester, SimulationWorld world) =>
    pumpApp(tester, world.h, areas: [simulationsArea(world.deps)]);
