import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../auth_widgets.dart';
import '../session_cubit.dart';
import 'login_cubit.dart';

/// Usa o [LoginCubit] e o [SessionCubit] do contexto.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() => context.read<LoginCubit>().submit(
    _email.text,
    _password.text,
    onSuccess: TextInput.finishAutofillContext,
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final session = context.watch<SessionCubit>().state;
    final notice = session is SessionSignedOut ? session.notice : null;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
          child: BlocBuilder<LoginCubit, LoginState>(
            builder: (context, state) => AutofillGroup(
              // Só o sucesso oferece guardar a senha.
              onDisposeAction: AutofillContextAction.cancel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (notice != null && !state.attempted) ...[
                    MessageBox(notice.message, isError: false),
                    const SizedBox(height: 24),
                  ],
                  Text('Controla Fluxo 3D', style: text.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    'Entre com a conta do sistema web.',
                    style: text.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  if (state.failure case final failure?) ...[
                    MessageBox(failure),
                    const SizedBox(height: 24),
                  ],
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    readOnly: state.busy,
                    autofillHints: const [AutofillHints.username],
                    decoration: InputDecoration(
                      labelText: 'E-mail',
                      hintText: 'voce@exemplo.com',
                      border: const OutlineInputBorder(),
                      errorText: state.emailError,
                      errorMaxLines: 4,
                    ),
                  ),
                  const SizedBox(height: 24),
                  PasswordField(
                    controller: _password,
                    label: 'Senha',
                    error: state.passwordError,
                    enabled: !state.busy,
                    onSubmitted: _submit,
                  ),
                  const SizedBox(height: 24),
                  SubmitButton(
                    label: 'Entrar',
                    busy: state.busy,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Esqueceu a senha? Fale com o administrador.',
                    style: text.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
