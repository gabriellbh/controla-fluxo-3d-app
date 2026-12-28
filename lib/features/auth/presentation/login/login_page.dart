import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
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
    final c = context.colors;
    final session = context.watch<SessionCubit>().state;
    final notice = session is SessionSignedOut ? session.notice : null;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xxl + AppSpacing.xxl,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: BlocBuilder<LoginCubit, LoginState>(
            builder: (context, state) => AutofillGroup(
              // Só o sucesso oferece guardar a senha.
              onDisposeAction: AutofillContextAction.cancel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.xl,
                children: [
                  if (notice != null && !state.attempted)
                    CfNote(kind: CfNoteKind.info, message: notice.message),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(
                        'Controla Fluxo 3D',
                        style: AppText.headline.copyWith(color: c.text),
                      ),
                      Text(
                        'Entre com a conta do sistema web.',
                        style: AppText.body.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                  if (state.failure case final failure?)
                    CfNote(kind: CfNoteKind.error, message: failure),
                  CfField(
                    label: 'E-mail',
                    controller: _email,
                    placeholder: 'voce@exemplo.com',
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    readOnly: state.busy,
                    autofillHints: const [AutofillHints.username],
                    error: state.emailError,
                  ),
                  PasswordField(
                    controller: _password,
                    label: 'Senha',
                    error: state.passwordError,
                    enabled: !state.busy,
                    onSubmitted: _submit,
                  ),
                  CfButton(
                    label: 'Entrar',
                    loading: state.busy,
                    onPressed: _submit,
                  ),
                  Text(
                    'Esqueceu a senha? Fale com o administrador.',
                    style: AppText.support.copyWith(color: c.textSecondary),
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
