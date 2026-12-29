import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/area_routes.dart';
import '../../../app/areas.dart';
import '../../../app/theme/app_icons.dart';
import '../../../core/open_forms.dart';
import '../../../core/records.dart';
import '../../channels/domain/channel_repository.dart';
import '../../materials/domain/material_type_repository.dart';
import '../../materials/domain/roll_repository.dart';
import '../../printers/domain/printer_repository.dart';
import '../../settings/domain/settings_repository.dart';
import '../domain/simulation_repository.dart';
import 'detail/simulation_detail_page.dart';
import 'form/simulation_form_page.dart';
import 'list/simulation_list_page.dart';

typedef SimulationsDeps = ({
  SimulationRepository simulations,
  PrinterRepository printers,
  MaterialTypeRepository types,
  RollRepository rolls,
  ChannelRepository channels,
  SettingsRepository settings,
  RecordChanges changes,
  OpenForms forms,
});

abstract final class SimulationRoutes {
  static const list = '/simulations';
  static const create = '/simulations/new';
  static String simulation(String id) => '/simulations/$id';
}

/// A única porta para uma simulação nova.
void openNewSimulation(BuildContext context) =>
    unawaited(context.push(SimulationRoutes.create));

/// A primeira aba.
AppArea simulationsArea(SimulationsDeps deps) => AppArea(
  path: SimulationRoutes.list,
  label: 'Simulações',
  icon: AppIcons.simulations,
  place: AreaPlace.tab,
  builder: (context) => SimulationListPage(deps: deps),
  routes: (root) => [
    formRoute(
      root,
      path: 'new',
      builder: (context, state) => SimulationFormPage(deps: deps),
    ),
    recordRoute(
      missingTitle: 'Esta simulação não existe mais',
      backLabel: 'Ver as simulações',
      listPath: SimulationRoutes.list,
      builder: (context, id) => SimulationDetailPage(deps: deps, id: id),
    ),
  ],
);
