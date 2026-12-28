import 'package:flutter/widgets.dart';

import '../../app/theme/app_dimens.dart';

/// Dois campos lado a lado, que viram uma coluna com a fonte ampliada.
class FieldPair extends StatelessWidget {
  const FieldPair(this.first, this.second, {super.key});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => isLargeText(context)
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [first, second],
        )
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
          children: [
            Expanded(child: first),
            Expanded(child: second),
          ],
        );
}
