/// Liga os produtos ao detalhe da simulação: `simulations` não conhece
/// `products` (DA13).
library;

import 'package:flutter/foundation.dart';

import '../core/errors/app_error.dart';
import '../features/products/presentation/origin/originated_section.dart';
import '../features/products/presentation/products_area.dart';
import '../features/simulations/presentation/simulations_area.dart';

SimulationSlots originSlots(ProductsDeps products) => (
  section: (simulation) => OriginatedSection(
    key: ValueKey(simulation.info.id),
    deps: products,
    simulation: simulation,
  ),
  deleteNote: (id) async {
    try {
      return switch ((await products.products.originatedFrom(id)).length) {
        0 => null,
        1 => 'Ela originou 1 produto, que continua no catálogo.',
        final count =>
          'Ela originou $count produtos, que continuam no catálogo.',
      };
    } on AppError {
      // A contagem não impede excluir.
      return 'Os produtos originados dela continuam no catálogo.';
    }
  },
);
