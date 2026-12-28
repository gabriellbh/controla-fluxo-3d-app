import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/lists/list_search_field.dart';
import '../../../../shared/lists/paged_list_cubit.dart';
import '../../../../shared/lists/paged_list_view.dart';
import '../../domain/channel.dart';
import '../channel_routes.dart';
import '../channel_status.dart';
import '../channel_texts.dart';
import 'channel_filter_sheet.dart';

typedef ChannelListCubit = PagedListCubit<ChannelSummary, ChannelFilters>;

class ChannelListPage extends StatefulWidget {
  const ChannelListPage({required this.deps, super.key});

  final ChannelsDeps deps;

  @override
  State<ChannelListPage> createState() => _ChannelListPageState();
}

class _ChannelListPageState extends State<ChannelListPage> {
  late final ChannelListCubit _cubit = PagedListCubit(
    load: widget.deps.channels.list,
    idOf: (channel) => channel.id,
    filters: const ChannelFilters(),
    changes: widget.deps.changes,
    entity: 'channel',
  )..load();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _filter() async {
    final chosen = await showChannelFilterSheet(
      context,
      current: _cubit.state.filters,
    );
    if (chosen != null && !_cubit.isClosed) await _cubit.applyFilters(chosen);
  }

  Widget _header() {
    final search = ListSearchField(cubit: _cubit, hint: 'Buscar nome');
    final filters =
        BlocBuilder<
          ChannelListCubit,
          PagedListState<ChannelSummary, ChannelFilters>
        >(
          bloc: _cubit,
          builder: (context, state) =>
              CfFilterButton(count: state.filters.activeCount, onTap: _filter),
        );
    return isLargeText(context)
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [search, filters],
          )
        : Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(child: search),
              filters,
            ],
          );
  }

  Widget _row(BuildContext context, ChannelSummary channel) {
    final String value;
    final String? spoken;
    final String subtitle;
    if (!channel.isConfigured) {
      value = notInformed;
      spoken = 'não informado';
      subtitle = 'Informe as taxas para usar em simulações e vendas';
    } else {
      final commission = formatPercent(channel.commission);
      final tax = formatPercent(channel.tax);
      final none = hasNoFees(channel);
      value = none ? 'Sem taxas' : '$commission + $tax';
      spoken = none ? null : 'comissão $commission, imposto $tax';
      final margin = 'margem ${formatPercent(channel.targetMargin)}';
      subtitle = isZero(channel.fixedFee)
          ? 'Margem ${formatPercent(channel.targetMargin)}'
          : '${formatMoney(channel.fixedFee)} '
                '${fixedFeeBasisLabels[channel.fixedFeeBasis]!.toLowerCase()}'
                ' · $margin';
    }
    return CfListRow(
      title: channel.name,
      value: value,
      valueSemantics: spoken,
      dimmed: channel.isArchived,
      subtitle: subtitle,
      details: channelStatus(channel),
      onTap: () => context.push(ChannelRoutes.channel(channel.id)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const AppMaxTextScale(
        max: AppTextScale.header,
        child: Text('Canais de venda'),
      ),
      actions: [
        IconButton(
          onPressed: () => context.push(ChannelRoutes.create),
          tooltip: 'Novo canal',
          icon: const Icon(AppIcons.add),
        ),
      ],
    ),
    body: PagedListView(
      cubit: _cubit,
      header: _header(),
      itemBuilder: _row,
      emptyTitle: 'Nenhum canal ativo',
      emptyMessage: 'Cadastre um canal para informar as taxas de cada venda.',
      createLabel: 'Novo canal',
      onCreate: () => context.push(ChannelRoutes.create),
      emptyFilteredTitle: 'Nenhum canal com esses filtros',
      errorTitle: 'Não foi possível carregar os canais',
    ),
  );
}
