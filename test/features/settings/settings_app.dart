import 'package:controla_fluxo_3d/app/default_printer_pending.dart';
import 'package:controla_fluxo_3d/features/printers/presentation/printers_area.dart';
import 'package:controla_fluxo_3d/features/settings/presentation/settings_area.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_app.dart';
import '../auth/auth_fakes.dart';
import '../channels/channels_fakes.dart';
import '../materials/materials_app.dart';
import '../materials/materials_fakes.dart';
import '../printers/printers_fakes.dart';
import 'settings_fakes.dart';

/// Os três bancos em memória sobre o mesmo aviso de mudanças.
class SettingsWorld {
  SettingsWorld() {
    settings = FakeSettings(printers.changes);
    channels = FakeChannels(printers.changes);
  }

  final printers = FakePrinters(FakeMaterials());
  late final FakeSettings settings;
  late final FakeChannels channels;
}

/// O aplicativo com Impressoras e Configurações, aberto em "Mais".
Future<GoRouter> openMoreWithSettings(
  WidgetTester tester,
  SessionHarness h,
  SettingsWorld world,
) => pumpApp(
  tester,
  h,
  areas: [
    printersArea((
      printers: world.printers,
      types: world.printers.materials.typeRepository,
      settings: world.settings,
      changes: world.printers.changes,
      forms: h.forms,
    )),
    settingsArea((
      settings: world.settings,
      channels: world.channels,
      changes: world.printers.changes,
      forms: h.forms,
      defaultPrinter: defaultPrinterPending(world.printers),
    )),
  ],
);

Future<GoRouter> openSettings(
  WidgetTester tester,
  SessionHarness h,
  SettingsWorld world,
) async {
  final router = await openMoreWithSettings(tester, h, world);
  await tapOn(tester, find.text('Configurações'));
  return router;
}
