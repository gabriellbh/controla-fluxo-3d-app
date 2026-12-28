import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_fakes.dart';
import '../channels/channels_fakes.dart';
import 'settings_app.dart';

Future<void> _guidelines(WidgetTester tester, String screen) async {
  await expectLater(
    tester,
    meetsGuideline(labeledTapTargetGuideline),
    reason: screen,
  );
  await expectLater(
    tester,
    meetsGuideline(androidTapTargetGuideline),
    reason: screen,
  );
  await expectLater(
    tester,
    meetsGuideline(iOSTapTargetGuideline),
    reason: screen,
  );
  await expectLater(
    tester,
    meetsGuideline(textContrastGuideline),
    reason: screen,
  );
}

void main() {
  testWidgets('CA-M006-12: configurações seguem as diretrizes de acesso', (
    tester,
  ) async {
    // Alta: um campo cortado pela rolagem pareceria um alvo pequeno.
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    final h = SessionHarness();
    final world = SettingsWorld();
    final channel = world.channels.addBlank('Loja própria', isDefault: true);
    world.channels.add(channelInput('Shopee'));

    final router = await openSettings(tester, h, world);
    await _guidelines(tester, '/settings');
    for (final location in [
      '/settings/energy',
      '/settings/maintenance',
      '/settings/labor',
      '/settings/production',
      '/settings/channels',
      '/settings/channels/$channel',
      '/settings/channels/$channel/edit',
    ]) {
      router.go(location);
      await tester.pumpAndSettle();
      await _guidelines(tester, location);
    }
    semantics.dispose();
  });
}
