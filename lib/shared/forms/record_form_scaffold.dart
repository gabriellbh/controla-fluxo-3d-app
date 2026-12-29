import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_typography.dart';
import '../../core/errors/app_error.dart';
import '../../core/open_forms.dart';
import '../components/components.dart';
import '../connection/connection_banner.dart';
import 'record_form_cubit.dart';

/// Textos de um formulário, que mudam com o nome do registro.
typedef RecordFormTexts = ({
  String title,
  String submit,

  /// Como "Rolo salvo."
  String saved,

  /// Como "O rolo não foi salvo."
  String failed,

  /// Como "Não sabemos se o rolo foi salvo".
  String unknown,
});

/// Formulário em tela cheia: cabeçalho, avisos, campos e a ação fixa acima do
/// teclado (RF-M003-04). Fica registrado em [OpenForms] enquanto aberto.
class RecordFormScaffold<V> extends StatefulWidget {
  const RecordFormScaffold({
    required this.cubit,
    required this.forms,
    required this.texts,
    required this.fields,
    required this.onSaved,
    required this.onDeleted,
    required this.onViewList,
    this.onReload,
    this.summary,
    this.focusNodes = const {},
    this.onLeave,
    this.actions,
    this.edgeToEdge = false,
    this.conflict,
    this.busy = false,
    super.key,
  });

  final RecordFormCubit<V> cubit;
  final OpenForms forms;
  final RecordFormTexts texts;
  final List<Widget> Function(BuildContext context, RecordFormState<V> state)
  fields;

  /// A tela decide para onde ir depois de salvar.
  final void Function(BuildContext context, String id) onSaved;
  final void Function(BuildContext context) onDeleted;
  final void Function(BuildContext context) onViewList;

  /// Resumo fixo acima da ação. [compact] com o teclado aberto.
  final Widget Function(
    BuildContext context,
    RecordFormState<V> state, {
    required bool compact,
  })?
  summary;

  /// Preencher os campos com os valores recarregados.
  final ValueChanged<V>? onReload;

  /// Por nome de campo, para o foco ir ao primeiro erro (RF-M003-22).
  final Map<String, FocusNode> focusNodes;

  /// Pergunta o que fazer ao sair com alterações; `true` fecha a tela. Sem
  /// ela, confirma o descarte.
  final Future<bool> Function(BuildContext context)? onLeave;

  /// Botões do rodapé no lugar do de salvar.
  final List<Widget> Function(BuildContext context, RecordFormState<V> state)?
  actions;

  /// Campos até as bordas, para seções que têm o próprio recuo.
  final bool edgeToEdge;

  /// Quando quem mudou não é o próprio registro.
  final ({String title, String message})? conflict;

  /// Algo ainda está sendo preparado: salvar espera.
  final bool busy;

  @override
  State<RecordFormScaffold<V>> createState() => _RecordFormScaffoldState<V>();
}

class _RecordFormScaffoldState<V> extends State<RecordFormScaffold<V>> {
  late final FormHandle _handle;
  final _scroll = ScrollController();

  RecordFormCubit<V> get _cubit => widget.cubit;

  @override
  void initState() {
    super.initState();
    _handle = widget.forms.register(isDirty: () => _cubit.state.dirty);
  }

  @override
  void dispose() {
    _handle.close();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    final navigator = Navigator.of(context);
    final leave =
        await (widget.onLeave?.call(context) ??
            showCfConfirm(
              context,
              title: 'Sair sem salvar?',
              message: 'O que você digitou será perdido.',
              confirmLabel: 'Descartar e sair',
              cancelLabel: 'Continuar editando',
              kind: CfConfirmKind.discard,
            ));
    if (leave && mounted) navigator.pop();
  }

  void _toast(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  void _focusFirstError(Map<String, String> errors) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.focusNodes[errors.keys.first]?.requestFocus();
      });

  void _onOutcome(RecordFormState<V> state) {
    switch (state.outcome) {
      case FormOutcome.saved:
        _toast(widget.texts.saved);
        widget.onSaved(context, state.savedId!);
      case FormOutcome.deleted:
        _toast('Este registro foi excluído.');
        widget.onDeleted(context);
      case FormOutcome.failed:
        // O aviso fica no topo (RN-M003-04).
        if (_scroll.hasClients) _scroll.jumpTo(0);
      case FormOutcome.conflict:
        unawaited(_conflict());
      case FormOutcome.unknownResult:
        unawaited(_unknown());
      case FormOutcome.editing ||
          FormOutcome.saving ||
          FormOutcome.sessionExpired:
        break;
    }
  }

  Future<void> _conflict() async {
    final reload = await showCfConfirm(
      context,
      title: widget.conflict?.title ?? 'Outra pessoa alterou este registro',
      message:
          widget.conflict?.message ??
          'Sua alteração não foi salva. Recarregar traz a versão atual e '
              'descarta o que você digitou.',
      confirmLabel: 'Recarregar',
      cancelLabel: 'Continuar vendo',
    );
    if (!mounted) return;
    if (reload) {
      await _cubit.reload();
    } else {
      _cubit.resume();
    }
  }

  Future<void> _unknown() async {
    final view = await showCfConfirm(
      context,
      title: widget.texts.unknown,
      message:
          'A conexão caiu depois do envio. Procure na lista antes de salvar '
          'de novo, para não duplicar.',
      confirmLabel: 'Conferir na lista',
      cancelLabel: 'Voltar ao formulário',
    );
    if (!mounted) return;
    _cubit.resume();
    if (view) widget.onViewList(context);
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<RecordFormCubit<V>, RecordFormState<V>>(
        bloc: _cubit,
        listener: (context, state) {},
        listenWhen: (before, after) {
          // Três mudanças independentes, sem repetir reação.
          if (before.generation != after.generation) {
            widget.onReload?.call(after.values);
          }
          if (before.attempt != after.attempt && after.errors.isNotEmpty) {
            _focusFirstError(after.errors);
          }
          if (before.outcome != after.outcome) _onOutcome(after);
          return false;
        },
        builder: _scaffold,
      );

  Widget _scaffold(BuildContext context, RecordFormState<V> state) {
    final saving = state.outcome == FormOutcome.saving;
    final failed = state.outcome == FormOutcome.failed;
    return PopScope(
      canPop: !state.dirty && !saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !saving) unawaited(_leave());
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: saving ? null : () => Navigator.of(context).maybePop(),
            tooltip: 'Fechar',
            icon: const Icon(AppIcons.close),
          ),
          title: AppMaxTextScale(
            max: AppTextScale.header,
            child: Text(widget.texts.title),
          ),
        ),
        body: LayoutBuilder(
          builder: (_, body) => Column(
            children: [
              const ConnectionBanner(form: true),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: widget.edgeToEdge
                      ? EdgeInsets.zero
                      : const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: widget.edgeToEdge ? 0 : AppSpacing.lg,
                    children: [
                      if (failed)
                        Padding(
                          padding: widget.edgeToEdge
                              ? const EdgeInsets.all(AppSpacing.lg)
                              : EdgeInsets.zero,
                          child: _failure(state.failure!),
                        ),
                      ...widget.fields(context, state),
                    ],
                  ),
                ),
              ),
              if (widget.summary != null)
                // Com teclado e fonte ampliada, o resumo rola em vez de empurrar
                // a ação para fora da tela.
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: body.maxHeight * 0.3),
                  child: SingleChildScrollView(
                    child: widget.summary!(
                      context,
                      state,
                      compact: MediaQuery.viewInsetsOf(context).bottom > 0,
                    ),
                  ),
                ),
              CfFooterActions(
                children:
                    widget.actions?.call(context, state) ??
                    [
                      CfButton(
                        label: failed
                            ? 'Tentar salvar de novo'
                            : widget.texts.submit,
                        loading: saving,
                        onPressed: widget.busy ? null : _cubit.submit,
                      ),
                    ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _failure(AppErrorCode code) => CfNote(
    kind: CfNoteKind.error,
    title: widget.texts.failed,
    message: [
      // Falta de conexão já tem a própria faixa.
      if (code != AppErrorCode.unavailable) code.message,
      'O que você digitou continua aqui.',
    ].join(' '),
  );
}
