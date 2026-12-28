import '../../../../shared/forms/record_action.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../domain/channel.dart';
import '../../domain/channel_repository.dart';

/// Um canal aberto e as ações sobre ele.
class ChannelDetailCubit extends RecordDetailCubit<Channel> with SingleAction {
  ChannelDetailCubit({
    required super.id,
    required this._channels,
    required super.changes,
  }) : super(read: () => _channels.find(id), entity: 'channel');

  final ChannelRepository _channels;

  Future<ActionResult?> setDefault(Channel channel) =>
      act(() => _channels.setDefault(channel.info.target));

  Future<ActionResult?> archive(Channel channel) =>
      act(() => _channels.archive(channel.info.target));

  Future<ActionResult?> reactivate(Channel channel) =>
      act(() => _channels.reactivate(channel.info.target));

  Future<ActionResult?> remove(Channel channel) =>
      act(() => _channels.remove(channel.info.id));
}
