import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/area_routes.dart';
import '../../../core/open_forms.dart';
import '../../../core/records.dart';
import '../domain/settings_repository.dart';
import 'energy/energy_form_page.dart';
import 'labor/labor_form_page.dart';
import 'maintenance/maintenance_form_page.dart';
import 'production/production_form_page.dart';

typedef SettingsDeps = ({
  SettingsRepository settings,
  RecordChanges changes,
  OpenForms forms,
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
