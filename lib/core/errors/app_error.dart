/// Falha do aplicativo. A mensagem vem do código; o texto original fica em
/// [cause] e nunca vai para a tela nem para o log de produção.
enum AppErrorCode {
  unavailable('Não foi possível conectar ao banco de dados.'),
  unknownResult('Não sabemos se foi salvo. Confira antes de tentar de novo.'),
  outdatedDatabase(
    'O banco de dados precisa ser atualizado. Fale com o administrador.',
  ),
  conflict('Outra pessoa alterou este registro.'),
  notFound('Registro não encontrado.'),
  duplicate('Já existe um registro com estes dados.'),
  inUse('O registro está em uso e não pode ser alterado.'),
  missingReference('Um item escolhido não existe mais.'),
  forbidden('Você não tem permissão para esta ação.'),
  sessionExpired('Sua sessão expirou. Entre novamente.'),
  invalidCredentials('E-mail ou senha inválidos.'),
  wrongCurrentPassword('A senha atual está incorreta.'),
  weakPassword('A senha é fraca demais. Use uma senha mais longa.'),
  samePassword('A nova senha deve ser diferente da atual.'),
  rateLimited('Muitas tentativas. Aguarde alguns minutos e tente de novo.'),
  fileTooLarge('A imagem deve ter até 2 MB.'),
  photoUpload('Não foi possível enviar a foto. Nada foi salvo.'),
  invalidFileType('Use uma imagem JPG, PNG ou WebP.'),
  dataChanged('Os dados mudaram durante a leitura. Tente novamente.'),
  unknown('Ocorreu um erro inesperado.');

  const AppErrorCode(this.message);

  final String message;
}

final class AppError implements Exception {
  const AppError(this.code, [this.cause]);

  final AppErrorCode code;
  final Object? cause;

  String get message => code.message;

  @override
  String toString() => 'AppError(${code.name})';
}
