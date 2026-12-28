import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/area_routes.dart';
import '../../../app/areas.dart';
import '../../../app/theme/app_icons.dart';
import '../../../core/open_forms.dart';
import '../../../core/records.dart';
import '../../channels/domain/channel_repository.dart';
import '../../channels/presentation/channel_routes.dart';
import '../../channels/presentation/list/channel_list_page.dart';
import '../domain/settings_repository.dart';
import 'energy/energy_form_page.dart';
import 'labor/labor_form_page.dart';
import 'maintenance/maintenance_form_page.dart';
import 'overview/settings_overview_page.dart';
import 'production/production_form_page.dart';

/// Pendência que vem de outra feature, montada em `app/` (DA13).
typedef PendingLink = ({String title, String action, String location});

/// `null`: nada falta. Falha sai como `AppError`.
typedef PendingCheck = Future<PendingLink?> Function();

typedef SettingsDeps = ({
  SettingsRepository settings,
  ChannelRepository channels,
  RecordChanges changes,
  OpenForms forms,
  PendingCheck defaultPrinter,
});

abstract final class SettingsRoutes {
  static const home = '/settings';
  static String energy([String? focus]) => _form('energy', focus);
  static String maintenance([String? focus]) => _form('maintenance', focus);
  static const labor = '/settings/labor';
  static const production = '/settings/production';

  static String _form(String name, String? focus) =>
      '/settings/$name${focus == null ? '' : '?focus=$focus'}';
}

/// "Configurações" em "Mais" (RF-M006-10).
AppArea settingsArea(SettingsDeps deps) => AppArea(
  path: SettingsRoutes.home,
  label: 'Configurações',
  icon: AppIcons.settings,
  place: AreaPlace.more,
  builder: (context) => SettingsOverviewPage(deps: deps),
  summary: (context) => const Text('Custos e canais'),
  routes: (root) => [
    ...categoryRoutes(deps, root),
    pageRoute(
      path: 'channels',
      builder: (context, state) => ChannelListPage(deps: _channels(deps)),
      routes: channelRoutes(_channels(deps), root),
    ),
  ],
);

ChannelsDeps _channels(SettingsDeps deps) =>
    (channels: deps.channels, changes: deps.changes, forms: deps.forms);

/// Os formulários das categorias, abaixo do resumo.
List<RouteBase> categoryRoutes(
  SettingsDeps deps,
  GlobalKey<NavigatorState> root,
) {
  GoRoute category(String path, Widget Function(String? focus) page) =>
      formRoute(
        root,
        path: path,
        builder: (context, state) => page(state.uri.queryParameters['focus']),
      );

  return [
    category('energy', (focus) => EnergyFormPage(deps: deps, focus: focus)),
    category(
      'maintenance',
      (focus) => MaintenanceFormPage(deps: deps, focus: focus),
    ),
    category('labor', (focus) => LaborFormPage(deps: deps)),
    category('production', (focus) => ProductionFormPage(deps: deps)),
  ];
}
