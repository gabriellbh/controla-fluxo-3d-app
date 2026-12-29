import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../core/open_forms.dart';
import '../features/materials/presentation/materials_area.dart';
import '../features/printers/presentation/printers_area.dart';
import '../features/products/presentation/products_area.dart';
import '../features/settings/presentation/settings_area.dart';
import '../features/simulations/presentation/simulations_area.dart';
import 'area_routes.dart';
import 'dev_tools.dart';
import 'gallery/component_gallery_page.dart';
import 'origin_slots.dart';
import 'sample/sample_area.dart';
import 'theme/app_icons.dart';

enum AreaPlace { tab, more }

/// Uma área do aplicativo (DA8). O que não está na lista não aparece
/// (RF-M003-06).
class AppArea {
  const AppArea({
    required this.path,
    required this.label,
    required this.icon,
    required this.place,
    required this.builder,
    this.routes,
    this.summary,
  });

  final String path;
  final String label;
  final IconData icon;
  final AreaPlace place;
  final WidgetBuilder builder;

  /// Telas abaixo de [path], criadas com `pageRoute`, `recordRoute` e
  /// `formRoute`. As fixas, como `new`, vêm antes de `:id`.
  final List<RouteBase> Function(GlobalKey<NavigatorState> root)? routes;

  /// Segunda linha em "Mais".
  final WidgetBuilder? summary;
}

/// Na ordem da barra inferior e de "Mais" (RF-M003-01).
List<AppArea> appAreas(
  OpenForms forms, {
  required PrintersDeps printers,
  required MaterialsDeps materials,
  required SettingsDeps settings,
  required SimulationsDeps simulations,
  required ProductsDeps products,
}) => [
  simulationsArea(simulations, slots: originSlots(products)),
  productsArea(products),
  printersArea(printers),
  materialsArea(materials),
  settingsArea(settings),
  if (devTools)
    AppArea(
      path: Routes.gallery,
      label: 'Galeria de componentes',
      icon: AppIcons.info,
      place: AreaPlace.more,
      builder: (context) => const ComponentGalleryPage(),
    ),
  if (devTools) sampleArea(forms),
];
