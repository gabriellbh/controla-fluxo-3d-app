import '../../../app/area_routes.dart';
import '../../../app/areas.dart';
import '../../../app/theme/app_icons.dart';
import '../../../core/open_forms.dart';
import '../../../core/records.dart';
import '../../materials/domain/material_type_repository.dart';
import '../../settings/domain/settings_repository.dart';
import '../domain/printer_repository.dart';
import 'detail/printer_detail_page.dart';
import 'form/printer_form_page.dart';
import 'incomplete_printers.dart';
import 'list/printer_list_page.dart';

typedef PrintersDeps = ({
  PrinterRepository printers,
  MaterialTypeRepository types,
  SettingsRepository settings,
  RecordChanges changes,
  OpenForms forms,
});

abstract final class PrinterRoutes {
  static const list = '/printers';
  static const create = '/printers/new';
  static String printer(String id) => '/printers/$id';
  static String edit(String id, [String? focus]) =>
      '/printers/$id/edit${focus == null ? '' : '?focus=$focus'}';
}

/// "Impressoras" em "Mais" (RF-M004-07).
AppArea printersArea(PrintersDeps deps) => AppArea(
  path: PrinterRoutes.list,
  label: 'Impressoras',
  icon: AppIcons.printers,
  place: AreaPlace.more,
  builder: (context) => PrinterListPage(deps: deps),
  summary: (context) => IncompletePrintersSummary(deps: deps),
  routes: (root) => [
    formRoute(
      root,
      path: 'new',
      builder: (context, state) => PrinterFormPage(deps: deps),
    ),
    recordRoute(
      missingTitle: 'Esta impressora não existe mais',
      backLabel: 'Ver as impressoras',
      listPath: PrinterRoutes.list,
      builder: (context, id) => PrinterDetailPage(deps: deps, id: id),
      routes: [
        formRoute(
          root,
          path: 'edit',
          builder: (context, state) => PrinterFormPage(
            deps: deps,
            id: state.pathParameters['id'],
            focus: state.uri.queryParameters['focus'],
          ),
        ),
      ],
    ),
  ],
);
