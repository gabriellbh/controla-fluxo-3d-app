import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/open_forms.dart';
import '../../../core/records.dart';
import '../domain/channel_repository.dart';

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
) => [];
