import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../auth_widgets.dart';
import '../session_cubit.dart';
import 'reauth_cubit.dart';

/// Abre a folha sobre a tela atual. O formulário por baixo continua montado.
Future<void> showSessionExpiredSheet(
  BuildContext context, {
  required ReauthCubit Function() create,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  // Arrastar fecharia durante o envio.
  enableDrag: false,
  builder: (_) => BlocProvider(
    create: (_) => create(),
    child: const _SessionExpiredSheet(),
  ),
);

class _SessionExpiredSheet extends StatefulWidget {
  const _SessionExpiredSheet();

  @override
  State<_SessionExpiredSheet> createState() => _SessionExpiredSheetState();
}

class _SessionExpiredSheetState extends State<_SessionExpiredSheet> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submit() => context.read<ReauthCubit>().submit(
    _password.text,
    onSuccess: TextInput.finishAutofillContext,
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final reauth = context.read<ReauthCubit>();
    return BlocListener<SessionCubit, SessionState>(
      // Sem sessão, o roteador já tira a tela e a folha.
      listener: (context, state) {
        if (state is SessionSignedIn) Navigator.of(context).pop();
      },
      child: BlocBuilder<ReauthCubit, ReauthState>(
        builder: (context, state) => PopScope(
          canPop: !state.busy,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: AutofillGroup(
                onDisposeAction: AutofillContextAction.cancel,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            'Entre de novo para continuar',
                            style: text.titleLarge,
                          ),
                        ),
                        const CloseButton(),
                      ],
                    ),
                    const Divider(),
                    Text(
                      'Sua sessão expirou. O formulário continua aberto.',
                      style: text.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    Text('Conta', style: text.bodySmall),
                    Text(reauth.account.email, style: text.titleMedium),
                    const SizedBox(height: 16),
                    if (state.failure case final failure?) ...[
                      MessageBox(failure),
                      const SizedBox(height: 16),
                    ],
                    PasswordField(
                      controller: _password,
                      label: 'Senha',
                      error: state.passwordError,
                      enabled: !state.busy,
                      onSubmitted: _submit,
                    ),
                    const SizedBox(height: 16),
                    SubmitButton(
                      label: 'Entrar e continuar',
                      busy: state.busy,
                      onPressed: _submit,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: state.busy
                          ? null
                          : context.read<SessionCubit>().signOut,
                      child: const Text('Usar outra conta'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Com outra conta, o que foi digitado é descartado.',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
