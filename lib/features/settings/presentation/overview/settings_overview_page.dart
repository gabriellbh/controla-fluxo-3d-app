import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/connection/connection_banner.dart';
import '../../../../shared/connection/resume_refresher.dart';
import '../../../../shared/format/authorship.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../../channels/presentation/channel_routes.dart';
import '../../domain/settings.dart';
import '../../domain/settings_rules.dart';
import '../settings_area.dart';
import 'overview_cubits.dart';
import 'pending_section.dart';

const _notConfigured = 'Não configurado';

/// Resumo das configurações, com o que falta para simular.
class SettingsOverviewPage extends StatefulWidget {
  const SettingsOverviewPage({required this.deps, super.key});

  final SettingsDeps deps;

  @override
  State<SettingsOverviewPage> createState() => _SettingsOverviewPageState();
}

class _SettingsOverviewPageState extends State<SettingsOverviewPage> {
  late final _settings = SettingsCubit(
    settings: widget.deps.settings,
    changes: widget.deps.changes,
  )..refresh();
  late final _channels = ChannelOverviewCubit(
    widget.deps.channels,
    widget.deps.changes,
  )..load();
  late final _printer = PendingCheckCubit(
    widget.deps.defaultPrinter,
    widget.deps.changes,
  )..load();

  @override
  void dispose() {
    _settings.close();
    _channels.close();
    _printer.close();
    super.dispose();
  }

  Future<void> _refresh() =>
      (_settings.refresh(), _channels.load(), _printer.load()).wait;

  void _open(String location) => context.push(location);

  String _maintenanceShortcut(MaintenanceInput maintenance) =>
      SettingsRoutes.maintenance(
        maintenance.mode == MaintenanceMode.direct
            ? 'costPerHour'
            : maintenance.monthlyBudget == null
            ? 'monthlyBudget'
            : 'monthlyHours',
      );

  /// Na ordem da tabela da spec. Verificação em andamento não mostra nada,
  /// para o bloco não piscar.
  List<Widget> _pending(
    Settings? settings,
    ChannelOverview channels,
    PendingCheckState printer,
  ) {
    final channel = channels.defaultChannel;
    final checked = channels.status == CheckStatus.ready;
    final items = settings == null
        ? [
            if (checked && channel?.isConfigured != true)
              PendingItem.defaultChannel,
          ]
        : pendingItems(
            energy: settings.energy,
            maintenance: settings.maintenance,
            labor: settings.labor,
            defaultChannel: channel == null
                ? null
                : (isConfigured: channel.isConfigured),
            checkChannel: checked,
          );
    return [
      for (final item in items)
        switch (item) {
          PendingItem.tariff => PendingRow(
            title: 'Tarifa de energia',
            action: 'Configurar',
            onTap: () => _open(SettingsRoutes.energy('tariff')),
          ),
          PendingItem.maintenance => PendingRow(
            title: 'Manutenção geral',
            support: 'Usada por impressoras sem manutenção própria.',
            action: 'Configurar',
            onTap: () => _open(_maintenanceShortcut(settings!.maintenance)),
          ),
          PendingItem.labor => PendingRow(
            title: 'Valor da hora de trabalho',
            support: 'Necessário quando houver tempo de trabalho.',
            action: 'Configurar',
            onTap: () => _open(SettingsRoutes.labor),
          ),
          PendingItem.defaultChannel when channel == null => PendingRow(
            title: 'Canal padrão',
            support:
                'Sem ele, escolha o canal e informe as taxas em cada '
                'simulação.',
            action: 'Escolher',
            onTap: () => _open(ChannelRoutes.list),
          ),
          PendingItem.defaultChannel => PendingRow(
            title: 'Taxas do canal ${channel!.name}',
            action: 'Configurar',
            onTap: () => _open(ChannelRoutes.edit(channel.id, 'commission')),
          ),
        },
      if (channels.status == CheckStatus.failed)
        CfNote(
          kind: CfNoteKind.error,
          message: 'Não foi possível verificar o canal padrão.',
          actionLabel: 'Tentar novamente',
          onAction: _channels.load,
        ),
      if (printer.link case final link?)
        PendingRow(
          title: link.title,
          action: link.action,
          onTap: () => _open(link.location),
        ),
      if (printer.status == CheckStatus.failed)
        CfNote(
          kind: CfNoteKind.error,
          message: 'Não foi possível verificar a impressora padrão.',
          actionLabel: 'Tentar novamente',
          onAction: _printer.load,
        ),
    ];
  }

  Widget _category(
    String title,
    String? value,
    String support,
    String location,
  ) => CfListRow(
    title: title,
    value: value ?? _notConfigured,
    valueSemantics: value == null ? null : spokenText(value),
    subtitle: support,
    showChevron: true,
    onTap: () => _open(location),
  );

  List<Widget> _categories(Settings settings) {
    final energy = settings.energy;
    final maintenance = settings.maintenance;
    final cost = generalMaintenance(maintenance);
    final labor = settings.labor.costPerHour;
    String? optional<T>(T? value, String Function(T) format) =>
        value == null ? null : format(value);
    return [
      _category(
        'Energia',
        optional(energy.tariff, formatTariff),
        energy.updatedOn == null
            ? 'Tarifa do kWh'
            : 'Atualizada em ${formatDate(energy.updatedOn)}',
        SettingsRoutes.energy(),
      ),
      _category(
        'Manutenção',
        optional(cost, formatCostPerHour),
        switch (maintenance.mode) {
          MaintenanceMode.direct => 'Valor por hora',
          MaintenanceMode.budget when cost == null => 'Orçamento por mês',
          MaintenanceMode.budget =>
            '${formatMoney(maintenance.monthlyBudget)} por mês ÷ '
                '${formatHours(maintenance.monthlyHours)}',
        },
        SettingsRoutes.maintenance(),
      ),
      _category(
        'Mão de obra',
        optional(labor, formatCostPerHour),
        'Valor da hora de trabalho',
        SettingsRoutes.labor,
      ),
      _category(
        'Produção',
        formatPercent(settings.production.failureRate),
        'Reserva para falhas',
        SettingsRoutes.production,
      ),
    ];
  }

  Widget _channelsRow(ChannelOverview channels) {
    final counts = channels.counts;
    return CfListRow(
      title: 'Canais de venda',
      value: counts == null ? null : '${counts.active}',
      subtitle: channels.countsFailed
          ? 'Não foi possível contar os canais.'
          : switch (counts?.notConfigured) {
              null => null,
              0 => 'Taxas e margem de cada canal',
              1 => '1 não configurado',
              final n => '$n não configurados',
            },
      showChevron: true,
      onTap: () => _open(ChannelRoutes.list),
    );
  }

  Widget _loadingValues(RecordDetailState<Settings> state) =>
      state.status == DetailStatus.failed ||
          state.status == DetailStatus.missing
      ? CfNote(
          kind: CfNoteKind.error,
          message: 'Não foi possível carregar as configurações.',
          actionLabel: 'Tentar novamente',
          onAction: _settings.refresh,
        )
      : Semantics(
          label: 'Carregando',
          child: const Column(
            spacing: AppSpacing.lg,
            children: [
              CfSkeleton(),
              CfSkeleton(widthFactor: 0.7),
              CfSkeleton(),
              CfSkeleton(widthFactor: 0.7),
            ],
          ),
        );

  Widget _content(
    BuildContext context,
    RecordDetailState<Settings> state,
    ChannelOverview channels,
    PendingCheckState printer,
  ) {
    final settings = state.record;
    final pending = _pending(settings, channels, printer);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          if (pending.isNotEmpty)
            CfSection(
              title: 'Falta configurar',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: pending,
              ),
            ),
          CfSection(
            title: 'Custos do negócio',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (settings != null && state.status == DetailStatus.failed)
                  CfNote(
                    kind: CfNoteKind.error,
                    message: 'Não foi possível atualizar as configurações.',
                    actionLabel: 'Tentar novamente',
                    onAction: _settings.refresh,
                  ),
                if (settings == null)
                  _loadingValues(state)
                else
                  ..._categories(settings),
              ],
            ),
          ),
          CfSection(title: 'Vendas e dados', child: _channelsRow(channels)),
          if (settings != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                formatAuthorship(settings.info),
                style: AppText.support.copyWith(
                  color: context.colors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RefreshOnResume(
    onRefresh: _refresh,
    child: Scaffold(
      appBar: AppBar(
        title: const AppMaxTextScale(
          max: AppTextScale.header,
          child: Text('Configurações'),
        ),
      ),
      body: Column(
        children: [
          const ConnectionBanner(),
          Expanded(
            child: BlocBuilder<SettingsCubit, RecordDetailState<Settings>>(
              bloc: _settings,
              builder: (context, settings) =>
                  BlocBuilder<ChannelOverviewCubit, ChannelOverview>(
                    bloc: _channels,
                    builder: (context, channels) =>
                        BlocBuilder<PendingCheckCubit, PendingCheckState>(
                          bloc: _printer,
                          builder: (context, printer) =>
                              _content(context, settings, channels, printer),
                        ),
                  ),
            ),
          ),
        ],
      ),
    ),
  );
}
