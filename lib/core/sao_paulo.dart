/// Horário de São Paulo, sem depender do fuso do aparelho.
///
/// O Brasil não tem horário de verão desde 2019, e o aplicativo só mostra datas
/// posteriores: o deslocamento é fixo. Se o horário de verão voltar, trocar por
/// uma base de fusos, só aqui.
library;

const _offset = Duration(hours: -3);

/// O instante como data e hora de parede em São Paulo, em um `DateTime` UTC.
DateTime inSaoPaulo(DateTime instant) => instant.toUtc().add(_offset);

/// "Hoje" em São Paulo, como `2026-12-28`.
String todayInSaoPaulo([DateTime Function() clock = DateTime.now]) =>
    inSaoPaulo(clock()).toIso8601String().substring(0, 10);
