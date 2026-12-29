/// Horário de São Paulo, sem depender do fuso do aparelho.
///
/// O Brasil não tem horário de verão desde 2019, e o aplicativo só mostra datas
/// posteriores: o deslocamento é fixo. Se o horário de verão voltar, trocar por
/// uma base de fusos, só aqui.
library;

const _offset = Duration(hours: -3);

/// O instante como data e hora de parede em São Paulo, em um `DateTime` UTC.
DateTime inSaoPaulo(DateTime instant) => instant.toUtc().add(_offset);

/// O instante em que o dia [day], como `2026-12-24`, começa em São Paulo,
/// mais [plusDays] dias.
String saoPauloDayStart(String day, [int plusDays = 0]) =>
    DateTime.parse('${day}T00:00:00Z')
        .add(Duration(days: plusDays))
        .subtract(_offset)
        .toIso8601String();

/// "Hoje" em São Paulo, como `2026-12-28`.
String todayInSaoPaulo([DateTime Function() clock = DateTime.now]) =>
    inSaoPaulo(clock()).toIso8601String().substring(0, 10);
