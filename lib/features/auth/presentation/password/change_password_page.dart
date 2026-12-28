import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/open_forms.dart';
import '../auth_widgets.dart';
import 'change_password_cubit.dart';

/// Usa o [ChangePasswordCubit] do contexto.
class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({required this.forms, super.key});

  final OpenForms forms;

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirmation = TextEditingController();
  late final FormHandle _form;

  bool get _dirty => [
    _current,
    _next,
    _confirmation,
  ].any((controller) => controller.text.isNotEmpty);

  @override
  void initState() {
    super.initState();
    _form = widget.forms.register(isDirty: () => _dirty);
  }

  @override
  void dispose() {
    _form.close();
    _current.dispose();
    _next.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _submit() => context.read<ChangePasswordCubit>().submit(
    current: _current.text,
    next: _next.text,
    confirmation: _confirmation.text,
  );

  void _done() {
    TextInput.finishAutofillContext();
    _form.close();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Senha trocada.')));
    Navigator.of(context).pop();
  }

  Future<void> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Sair sem salvar?'),
        content: const Text('O que você digitou será perdido.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continuar editando'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Descartar e sair'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<ChangePasswordCubit, ChangePasswordState>(
        listener: (context, state) {
          if (state.done) _done();
        },
        builder: (context, state) => ListenableBuilder(
          listenable: Listenable.merge([_current, _next, _confirmation]),
          builder: (context, child) => PopScope(
            canPop: !state.busy && !_dirty,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && !state.busy) _confirmDiscard();
            },
            child: child!,
          ),
          child: _scaffold(state),
        ),
      );

  Widget _scaffold(ChangePasswordState state) => Scaffold(
    appBar: AppBar(
      leading: const CloseButton(),
      title: const Text('Trocar senha'),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: AutofillGroup(
                onDisposeAction: AutofillContextAction.cancel,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.failure case final failure?) ...[
                      MessageBox(failure),
                      const SizedBox(height: 16),
                    ],
                    PasswordField(
                      controller: _current,
                      label: 'Senha atual',
                      error: state.currentError,
                      enabled: !state.busy,
                    ),
                    const SizedBox(height: 24),
                    PasswordField(
                      controller: _next,
                      label: 'Nova senha',
                      autofillHint: AutofillHints.newPassword,
                      error: state.nextError,
                      enabled: !state.busy,
                    ),
                    const SizedBox(height: 24),
                    PasswordField(
                      controller: _confirmation,
                      label: 'Repita a nova senha',
                      autofillHint: AutofillHints.newPassword,
                      error: state.confirmationError,
                      helper: 'Mínimo de 10 caracteres.',
                      enabled: !state.busy,
                      onSubmitted: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SubmitButton(
              label: 'Trocar senha',
              busy: state.busy,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    ),
  );
}
