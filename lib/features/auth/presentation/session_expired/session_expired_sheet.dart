import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/components/components.dart';
import '../auth_widgets.dart';
import '../session_cubit.dart';
import 'reauth_cubit.dart';

/// Abre a folha sobre a tela atual. O formulário por baixo continua montado.
Future<void> showSessionExpiredSheet(
  BuildContext context, {
  required ReauthCubit Function() create,
}) => showCfSheet<void>(
  context,
  title: 'Entre de novo para continuar',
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
    final c = context.colors;
    final reauth = context.read<ReauthCubit>();
    final secondary = AppText.support.copyWith(color: c.textSecondary);
    return BlocListener<SessionCubit, SessionState>(
      // Sem sessão, o roteador já tira a tela e a folha.
      listener: (context, state) {
        if (state is SessionSignedIn) Navigator.of(context).pop();
      },
      child: BlocBuilder<ReauthCubit, ReauthState>(
        builder: (context, state) => PopScope(
          canPop: !state.busy,
          child: AutofillGroup(
            onDisposeAction: AutofillContextAction.cancel,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.lg,
              children: [
                Text(
                  'Sua sessão expirou. O formulário continua aberto.',
                  style: AppText.body.copyWith(color: c.textSecondary),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Conta', style: secondary),
                    Text(
                      reauth.account.email,
                      style: AppText.bodyStrong.copyWith(color: c.text),
                    ),
                  ],
                ),
                if (state.failure case final failure?)
                  CfNote(kind: CfNoteKind.error, message: failure),
                PasswordField(
                  controller: _password,
                  label: 'Senha',
                  error: state.passwordError,
                  enabled: !state.busy,
                  onSubmitted: _submit,
                ),
                CfButton(
                  label: 'Entrar e continuar',
                  loading: state.busy,
                  onPressed: _submit,
                ),
                CfButton(
                  label: 'Usar outra conta',
                  variant: CfButtonVariant.text,
                  onPressed: state.busy
                      ? null
                      : context.read<SessionCubit>().signOut,
                ),
                Text(
                  'Com outra conta, o que foi digitado é descartado.',
                  style: secondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
