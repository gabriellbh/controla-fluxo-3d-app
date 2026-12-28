/// Constante de compilação: em produção, o que depende dela sai do pacote
/// (RF-M003-09).
const devTools = String.fromEnvironment('APP_ENV') == 'dev';
