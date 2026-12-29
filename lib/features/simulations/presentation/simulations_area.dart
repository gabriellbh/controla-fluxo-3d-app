import 'dart:async';

import 'package:flutter/widgets.dart' hide Simulation;
import 'package:go_router/go_router.dart';

import '../../../app/area_routes.dart';
import '../../../app/areas.dart';
import '../../../app/theme/app_icons.dart';
import '../../../core/draft_store.dart';
import '../../../core/open_forms.dart';
import '../../../core/records.dart';
import '../../../shared/forms/missing_record.dart';
import '../../channels/domain/channel_repository.dart';
import '../../materials/domain/material_type_repository.dart';
import '../../materials/domain/roll_repository.dart';
import '../../printers/domain/printer_repository.dart';
import '../../settings/domain/settings_repository.dart';
import '../domain/simulation.dart';
import '../domain/simulation_repository.dart';
import 'compare/compare_simulations_page.dart';
import 'detail/simulation_detail_page.dart';
import 'form/draft_codec.dart';
import 'form/resume_sheet.dart';
import 'form/simulation_form_page.dart';
import 'list/comparison_selection.dart';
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
  DraftStore drafts,

  /// A conta com sessão, dona do rascunho.
  String? Function() account,
});

/// O que outras áreas põem no detalhe, ligado em `app/` (DA13).
typedef SimulationSlots = ({
  /// Abaixo das ações principais.
  Widget Function(Simulation simulation) section,

  /// Frase que completa a confirmação de exclusão; nula sem o que dizer.
  Future<String?> Function(String id) deleteNote,
});

abstract final class SimulationRoutes {
  static const list = '/simulations';
  static const create = '/simulations/new';
  static String simulation(String id) => '/simulations/$id';
  static String edit(String id) => '/simulations/$id/edit';
  static String update(String id) => '${edit(id)}?update=1';
  static String withChannel(String id, String channel) =>
      '${edit(id)}?channel=$channel';

  /// Cópia: não passa por `openNewSimulation`, porque não mexe no rascunho.
  static String copy(String id) => '/simulations/new?from=$id';
  static String compare(List<String> ids) =>
      '/simulations/compare?ids=${ids.join(',')}';
}

var _opening = false;

/// A única porta para uma simulação nova: com rascunho, pergunta antes.
Future<void> openNewSimulation(
  BuildContext context,
  SimulationsDeps deps,
) async {
  if (_opening) return;
  _opening = true;
  var location = SimulationRoutes.create;
  try {
    final account = deps.account();
    final draft = account == null ? null : await _readDraft(deps, account);
    if (!context.mounted) return;
    if (draft != null) {
      final resume = await showResumeSheet(context, draft);
      if (resume == null || !context.mounted) return;
      if (resume) {
        location = '$location?resume=1';
      } else {
        await deps.drafts.delete(account!, DraftKind.simulation);
      }
    }
  } finally {
    _opening = false;
  }
  if (context.mounted) unawaited(context.push(location));
}

/// Versão desconhecida ou leitura com falha valem como sem rascunho.
Future<StoredDraft?> _readDraft(SimulationsDeps deps, String account) async {
  try {
    final data = await deps.drafts.read(account, DraftKind.simulation);
    if (data == null) return null;
    final draft = decodeDraft(data);
    if (draft == null) {
      await deps.drafts.delete(account, DraftKind.simulation);
    }
    return draft;
  } on Object {
    return null;
  }
}

Widget _missing(BuildContext context) => MissingRecordScreen(
  title: 'Esta simulação não existe mais',
  backLabel: 'Ver as simulações',
  onBack: () => context.go(SimulationRoutes.list),
);

/// A primeira aba.
AppArea simulationsArea(SimulationsDeps deps, {SimulationSlots? slots}) {
  // Da lista e do "Comparar com outras" do detalhe.
  final selection = ComparisonSelection();
  return AppArea(
    path: SimulationRoutes.list,
    label: 'Simulações',
    icon: AppIcons.simulations,
    place: AreaPlace.tab,
    builder: (context) => SimulationListPage(deps: deps, selection: selection),
    routes: (root) => [
      formRoute(
        root,
        path: 'new',
        builder: (context, state) {
          final from = state.uri.queryParameters['from'];
          if (from != null && !isRecordId(from)) return _missing(context);
          return SimulationFormPage(
            deps: deps,
            resume: state.uri.queryParameters['resume'] == '1',
            copyOf: from,
          );
        },
      ),
      formRoute(
        root,
        path: 'compare',
        builder: (context, state) => CompareSimulationsPage(
          deps: deps,
          ids: comparedIds(state.uri.queryParameters['ids']),
        ),
      ),
      formRoute(
        root,
        path: ':id/edit',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return isRecordId(id)
              ? SimulationFormPage(
                  deps: deps,
                  editId: id,
                  update: state.uri.queryParameters['update'] == '1',
                  channelId: state.uri.queryParameters['channel'],
                )
              : _missing(context);
        },
      ),
      recordRoute(
        missingTitle: 'Esta simulação não existe mais',
        backLabel: 'Ver as simulações',
        listPath: SimulationRoutes.list,
        builder: (context, id) => SimulationDetailPage(
          deps: deps,
          id: id,
          selection: selection,
          slots: slots,
        ),
      ),
    ],
  );
}
