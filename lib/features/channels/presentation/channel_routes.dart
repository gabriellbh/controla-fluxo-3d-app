import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../app/area_routes.dart';
import '../../../core/open_forms.dart';
import '../../../core/records.dart';
import '../domain/channel_repository.dart';
import 'detail/channel_detail_page.dart';
import 'form/channel_form_page.dart';

typedef ChannelsDeps = ({
  ChannelRepository channels,
  RecordChanges changes,
  OpenForms forms,
});

abstract final class ChannelRoutes {
  static const list = '/settings/channels';
  static const create = '/settings/channels/new';
  static String channel(String id) => '/settings/channels/$id';
  static String edit(String id, [String? focus]) =>
      '/settings/channels/$id/edit${focus == null ? '' : '?focus=$focus'}';
}

/// Telas abaixo da lista de canais.
List<RouteBase> channelRoutes(
  ChannelsDeps deps,
  GlobalKey<NavigatorState> root,
) => [
  formRoute(
    root,
    path: 'new',
    builder: (context, state) => ChannelFormPage(deps: deps),
  ),
  recordRoute(
    missingTitle: 'Este canal não existe mais',
    backLabel: 'Ver os canais',
    listPath: ChannelRoutes.list,
    builder: (context, id) => ChannelDetailPage(deps: deps, id: id),
    routes: [
      formRoute(
        root,
        path: 'edit',
        builder: (context, state) => ChannelFormPage(
          deps: deps,
          id: state.pathParameters['id'],
          focus: state.uri.queryParameters['focus'],
        ),
      ),
    ],
  ),
];
