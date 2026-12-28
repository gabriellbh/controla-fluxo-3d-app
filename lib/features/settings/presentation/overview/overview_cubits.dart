/// Três cubits independentes: a falha de um não derruba o resto
/// (RN-M006-02).
library;

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/records.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../../channels/domain/channel.dart';
import '../../../channels/domain/channel_repository.dart';
import '../../domain/settings.dart';
import '../../domain/settings_repository.dart';
import '../settings_area.dart';

/// Os valores das categorias.
class SettingsCubit extends RecordDetailCubit<Settings> {
  SettingsCubit({
    required SettingsRepository settings,
    required RecordChanges changes,
  }) : super(read: settings.get, id: '') {
    _changes = changes.of('settings').listen((_) => unawaited(refresh()));
  }

  late final StreamSubscription<RecordChange> _changes;

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}

enum CheckStatus { loading, ready, failed }

/// O canal padrão e as contagens, cada um com a própria falha.
final class ChannelOverview {
  const ChannelOverview({
    this.status = CheckStatus.loading,
    this.defaultChannel,
    this.counts,
    this.countsFailed = false,
  });

  /// Da verificação do padrão.
  final CheckStatus status;
  final ChannelSummary? defaultChannel;
  final ChannelCounts? counts;
  final bool countsFailed;
}

class ChannelOverviewCubit extends Cubit<ChannelOverview> {
  ChannelOverviewCubit(this._channels, RecordChanges changes)
    : super(const ChannelOverview()) {
    _changes = changes.of('channel').listen((_) => unawaited(load()));
  }

  final ChannelRepository _channels;
  late final StreamSubscription<RecordChange> _changes;
  int _request = 0;

  /// Na releitura, o que já foi lido continua na tela até a resposta.
  Future<void> load() async {
    final request = ++_request;
    var status = CheckStatus.ready;
    ChannelSummary? channel;
    ChannelCounts? counts;

    Future<void> readDefault() async {
      try {
        channel = await _channels.findDefault();
      } on Object {
        status = CheckStatus.failed;
      }
    }

    Future<void> readCounts() async {
      try {
        counts = await _channels.counts();
      } on Object {
        counts = null;
      }
    }

    await (readDefault(), readCounts()).wait;
    if (isClosed || request != _request) return;
    emit(
      ChannelOverview(
        status: status,
        defaultChannel: channel,
        counts: counts,
        countsFailed: counts == null,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}

typedef PendingCheckState = ({CheckStatus status, PendingLink? link});

/// O item da impressora, que chega pronto de `app/`.
class PendingCheckCubit extends Cubit<PendingCheckState> {
  PendingCheckCubit(this._check, RecordChanges changes)
    : super((status: CheckStatus.loading, link: null)) {
    _changes = changes.of('printer').listen((_) => unawaited(load()));
  }

  final PendingCheck _check;
  late final StreamSubscription<RecordChange> _changes;
  int _request = 0;

  Future<void> load() async {
    final request = ++_request;
    PendingCheckState result;
    try {
      result = (status: CheckStatus.ready, link: await _check());
    } on Object {
      result = (status: CheckStatus.failed, link: null);
    }
    if (!isClosed && request == _request) emit(result);
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
