import 'package:flutter/widgets.dart';

import '../../../shared/components/components.dart';

/// Arquivada, completa ou incompleta.
Widget printerStatus({required bool archived, required bool complete}) =>
    archived
    ? const CfStatus(CfStatusKind.archived, label: 'Arquivada')
    : CfStatus(complete ? CfStatusKind.complete : CfStatusKind.incomplete);
