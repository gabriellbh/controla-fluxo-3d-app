import 'package:flutter_bloc/flutter_bloc.dart';

const minCompared = 2;
const maxCompared = 4;

/// Os escolhidos para comparar, na ordem da escolha; nulo fora da seleção.
/// Independe do que a lista tem carregado (RN-M009-04).
class ComparisonSelection extends Cubit<List<String>?> {
  ComparisonSelection() : super(null);

  void start([String? id]) => emit([?id]);

  void toggle(String id) {
    final ids = state ?? const [];
    if (ids.contains(id)) {
      emit([
        for (final item in ids)
          if (item != id) item,
      ]);
    } else if (ids.length < maxCompared) {
      emit([...ids, id]);
    }
  }

  void stop() => emit(null);
}
