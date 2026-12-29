import '../../../shared/components/components.dart';
import '../domain/simulation.dart';

CfStatus simulationStatus(SimulationStatus status) => CfStatus(switch (status) {
  SimulationStatus.underReview => CfStatusKind.inReview,
  SimulationStatus.approved => CfStatusKind.approved,
});

/// Como "4 peças".
String piecesLabel(int pieces) => pieces == 1 ? '1 peça' : '$pieces peças';
