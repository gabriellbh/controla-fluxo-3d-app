import 'package:go_router/go_router.dart';

import '../../../app/area_routes.dart';
import '../../../app/areas.dart';
import '../../../app/theme/app_icons.dart';
import '../../../core/open_forms.dart';
import '../../../core/records.dart';
import '../domain/material_type_repository.dart';
import '../domain/roll_repository.dart';
import 'materials_page.dart';
import 'rolls/roll_detail_page.dart';
import 'rolls/roll_form_page.dart';
import 'types/material_type_detail_page.dart';
import 'types/material_type_form_page.dart';

typedef MaterialsDeps = ({
  MaterialTypeRepository types,
  RollRepository rolls,
  RecordChanges changes,
  OpenForms forms,
});

abstract final class MaterialRoutes {
  static const rolls = '/materials';
  static const types = '/materials?view=types';
  static const newType = '/materials/types/new';
  static const newRoll = '/materials/new';

  /// Os rolos de um tipo. [n] distingue um pedido repetido do anterior.
  static String rollsOfType(String id, String name) => Uri(
    path: rolls,
    queryParameters: {
      'type': id,
      'name': name,
      'n': '${DateTime.now().microsecondsSinceEpoch}',
    },
  ).toString();
  static String type(String id) => '/materials/types/$id';
  static String editType(String id) => '/materials/types/$id/edit';
  static String roll(String id) => '/materials/$id';
  static String editRoll(String id) => '/materials/$id/edit';
  static String duplicate(String id) => '/materials/new?from=$id';
}

/// "Materiais" em "Mais" (RF-M005-09).
AppArea materialsArea(MaterialsDeps deps) => AppArea(
  path: MaterialRoutes.rolls,
  label: 'Materiais',
  icon: AppIcons.materials,
  place: AreaPlace.more,
  builder: (context) => MaterialsPage(deps: deps),
  routes: (root) => [
    formRoute(
      root,
      path: 'new',
      builder: (context, state) =>
          RollFormPage(deps: deps, from: state.uri.queryParameters['from']),
    ),
    // Tipos é uma visão de Materiais, sem empilhar; as telas de um tipo, sim.
    GoRoute(
      path: 'types',
      redirect: (context, state) =>
          state.uri.path == '/materials/types' ? MaterialRoutes.types : null,
      routes: [
        formRoute(
          root,
          path: 'new',
          builder: (context, state) => MaterialTypeFormPage(deps: deps),
        ),
        recordRoute(
          missingTitle: 'Este tipo não existe mais',
          backLabel: 'Ver os tipos',
          listPath: MaterialRoutes.types,
          builder: (context, id) => MaterialTypeDetailPage(deps: deps, id: id),
          routes: [
            formRoute(
              root,
              path: 'edit',
              builder: (context, state) => MaterialTypeFormPage(
                deps: deps,
                id: state.pathParameters['id'],
              ),
            ),
          ],
        ),
      ],
    ),
    recordRoute(
      missingTitle: 'Este rolo não existe mais',
      backLabel: 'Ver os rolos',
      listPath: MaterialRoutes.rolls,
      builder: (context, id) => RollDetailPage(deps: deps, id: id),
      routes: [
        formRoute(
          root,
          path: 'edit',
          builder: (context, state) =>
              RollFormPage(deps: deps, id: state.pathParameters['id']),
        ),
      ],
    ),
  ],
);
