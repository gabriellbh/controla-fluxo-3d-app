import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/format/authorship.dart';
import '../../../../shared/format/formats.dart';
import '../../../../shared/format/spoken.dart';
import '../../../../shared/forms/in_use_dialog.dart';
import '../../../../shared/forms/record_action.dart';
import '../../../../shared/forms/record_detail_scaffold.dart';
import '../../domain/channel.dart';
import '../channel_routes.dart';
import '../channel_status.dart';
import '../channel_texts.dart';
import 'channel_detail_cubit.dart';

enum _Action { edit, setDefault, archive, reactivate, remove }

const _noDefault = 'O sistema fica sem canal padrão.';

class ChannelDetailPage extends StatefulWidget {
  const ChannelDetailPage({required this.deps, required this.id, super.key});

  final ChannelsDeps deps;
  final String id;

  @override
  State<ChannelDetailPage> createState() => _ChannelDetailPageState();
}

class _ChannelDetailPageState extends State<ChannelDetailPage> {
  late final _cubit = ChannelDetailCubit(
    id: widget.id,
    channels: widget.deps.channels,
    changes: widget.deps.changes,
  )..refresh();

  /// Fica na tela até a próxima ação (RN-M003-04).
  String? _error;

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _toast(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  void _leave(String message) {
    _toast(message);
    context.go(ChannelRoutes.list);
  }

  /// Executa e trata o que é comum: excluído, conflito e falha.
  Future<void> _run(
    Future<ActionResult?> Function() action, {
    required String done,
    String? duplicate,
  }) async {
    setState(() => _error = null);
    final result = await action();
    if (result == null || !mounted) return;
    switch (result.error) {
      case null:
        _toast(done);
      case AppErrorCode.notFound:
        _leave('Este registro foi excluído.');
      case final code:
        setState(
          () => _error = code == AppErrorCode.duplicate
              ? duplicate ?? code.message
              : code.message,
        );
        if (code == AppErrorCode.conflict) await _cubit.refresh();
    }
  }

  Future<void> _archive(Channel channel) async {
    final confirmed = await showCfConfirm(
      context,
      title: 'Arquivar ${channel.name}?',
      message: [
        'Ele deixa de aparecer em novas simulações e vendas.',
        if (channel.isDefault) _noDefault,
      ].join(' '),
      confirmLabel: 'Arquivar canal',
      cancelLabel: 'Cancelar',
    );
    if (!confirmed || !mounted) return;
    await _run(() => _cubit.archive(channel), done: 'Canal arquivado.');
  }

  Future<void> _remove(Channel channel) async {
    final confirmed = await showCfConfirm(
      context,
      title: 'Excluir ${channel.name}?',
      message: [
        'O canal não pode ser recuperado.',
        if (channel.isDefault) _noDefault,
      ].join(' '),
      confirmLabel: 'Excluir canal',
      cancelLabel: 'Cancelar',
      kind: CfConfirmKind.destructive,
    );
    if (!confirmed || !mounted) return;
    setState(() => _error = null);
    final result = await _cubit.remove(channel);
    if (result == null || !mounted) return;
    switch (result.error) {
      case null || AppErrorCode.notFound:
        _leave('Canal excluído.');
      case AppErrorCode.inUse:
        final archive = await showInUseDialog(
          context,
          title: '${channel.name} não pode ser excluído',
          message:
              'Ele está em uso. Você pode arquivá-lo: ele sai das escolhas e '
              'o histórico continua.',
          archiveLabel: channel.isArchived ? null : 'Arquivar canal',
        );
        if (archive && mounted) {
          await _run(() => _cubit.archive(channel), done: 'Canal arquivado.');
        }
      case final code:
        setState(() => _error = code.message);
    }
  }

  Future<void> _actions() async {
    final channel = _cubit.state.record;
    if (channel == null) return;
    final action = await showCfActionSheet<_Action>(
      context,
      title: channel.name,
      actions: [
        const CfAction(
          value: _Action.edit,
          label: 'Editar',
          icon: AppIcons.adjusted,
        ),
        if (!channel.isDefault && !channel.isArchived)
          const CfAction(
            value: _Action.setDefault,
            label: 'Definir como padrão',
            icon: AppIcons.favorite,
          ),
        channel.isArchived
            ? const CfAction(
                value: _Action.reactivate,
                label: 'Reativar',
                icon: AppIcons.unarchive,
              )
            : const CfAction(
                value: _Action.archive,
                label: 'Arquivar',
                icon: AppIcons.archived,
              ),
        const CfAction(
          value: _Action.remove,
          label: 'Excluir',
          icon: AppIcons.delete,
          danger: true,
        ),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _Action.edit:
        await context.push(ChannelRoutes.edit(channel.info.id));
      case _Action.setDefault:
        await _run(
          () => _cubit.setDefault(channel),
          done: 'Canal padrão definido.',
        );
      case _Action.archive:
        await _archive(channel);
      case _Action.reactivate:
        await _run(
          () => _cubit.reactivate(channel),
          done: 'Canal reativado.',
          duplicate:
              'Já existe um canal ativo com este nome. Renomeie um deles antes '
              'de reativar.',
        );
      case _Action.remove:
        await _remove(channel);
    }
  }

  Widget _value(String label, String formatted) => CfKeyValue(
    label: label,
    value: formatted,
    valueSemantics: spokenText(formatted),
  );

  List<Widget> _content(BuildContext context, Channel channel) {
    final status = channelStatus(channel);
    return [
      if (_error != null) CfNote(kind: CfNoteKind.error, message: _error!),
      if (status != null) ...[status, const SizedBox(height: AppSpacing.md)],
      if (!channel.isConfigured) ...[
        const CfNote(
          kind: CfNoteKind.warning,
          message: 'Informe as taxas para usar em simulações e vendas.',
        ),
        const SizedBox(height: AppSpacing.sm),
        CfButton(
          label: 'Configurar canal',
          onPressed: () =>
              context.push(ChannelRoutes.edit(channel.info.id, 'commission')),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      _value('Comissão', formatPercent(channel.commission)),
      _value('Imposto', formatPercent(channel.tax)),
      _value('Margem desejada', formatPercent(channel.targetMargin)),
      _value('Taxa fixa', formatMoney(channel.fixedFee)),
      CfKeyValue(
        label: 'Cobrança da taxa fixa',
        value: fixedFeeBasisLabels[channel.fixedFeeBasis],
      ),
      _value('Embalagem por peça', formatMoney(channel.packagingCost)),
      if (channel.notes != null)
        CfKeyValue(label: 'Observações', value: channel.notes),
      const SizedBox(height: AppSpacing.lg),
      Text(
        formatAuthorship(channel.info),
        style: AppText.support.copyWith(color: context.colors.textSecondary),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => RecordDetailScaffold<Channel>(
    cubit: _cubit,
    title: 'Canal de venda',
    titleOf: (channel) => channel.name,
    actions: [
      IconButton(
        onPressed: _actions,
        tooltip: 'Ações do canal',
        icon: const Icon(AppIcons.actions),
      ),
    ],
    errorTitle: 'Não foi possível carregar o canal',
    missingTitle: 'Este canal não existe mais',
    backLabel: 'Ver os canais',
    onBack: () => context.go(ChannelRoutes.list),
    builder: _content,
  );
}
