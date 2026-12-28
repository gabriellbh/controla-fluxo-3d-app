import 'package:controla_fluxo_3d/app/areas.dart';
import 'package:controla_fluxo_3d/app/theme/app_icons.dart';
import 'package:controla_fluxo_3d/features/channels/presentation/channel_routes.dart';
import 'package:controla_fluxo_3d/features/channels/presentation/list/channel_list_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_app.dart';
import '../auth/auth_fakes.dart';
import '../materials/materials_app.dart';
import 'channels_fakes.dart';

/// A lista de canais como área própria, sem o resumo de Configurações.
Future<GoRouter> openChannels(
  WidgetTester tester,
  SessionHarness h,
  FakeChannels db,
) async {
  final deps = (channels: db, changes: db.changes, forms: h.forms);
  final router = await pumpApp(
    tester,
    h,
    areas: [
      AppArea(
        path: ChannelRoutes.list,
        label: 'Canais de venda',
        icon: AppIcons.sales,
        place: AreaPlace.more,
        builder: (context) => ChannelListPage(deps: deps),
        routes: (root) => channelRoutes(deps, root),
      ),
    ],
  );
  await tapOn(tester, find.text('Canais de venda'));
  return router;
}
