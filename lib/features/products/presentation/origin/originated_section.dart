import 'dart:async';

import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_dimens.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/records.dart';
import '../../../../shared/components/components.dart';
import '../../../../shared/forms/record_detail_cubit.dart';
import '../../../simulations/domain/simulation.dart';
import '../../domain/product.dart';
import '../products_area.dart';
import 'originated_links.dart';

/// No detalhe da simulação: criar o produto e ver os já criados. Uma falha
/// aqui não afeta o resto da tela (RN-M010-09).
class OriginatedSection extends StatefulWidget {
  const OriginatedSection({
    required this.deps,
    required this.simulation,
    super.key,
  });

  final ProductsDeps deps;
  final Simulation simulation;

  @override
  State<OriginatedSection> createState() => _OriginatedSectionState();
}

class _OriginatedSectionState extends State<OriginatedSection> {
  late final _cubit = RecordDetailCubit<List<OriginatedProduct>>(
    read: () => widget.deps.products.originatedFrom(widget.simulation.info.id),
    id: '',
  )..refresh();
  late final StreamSubscription<RecordChange> _changes;

  @override
  void initState() {
    super.initState();
    _changes = widget.deps.changes
        .of('product')
        .listen((_) => _cubit.refresh());
  }

  @override
  void dispose() {
    unawaited(_changes.cancel());
    _cubit.close();
    super.dispose();
  }

  List<Widget> _products(
    BuildContext context,
    RecordDetailState<List<OriginatedProduct>> state,
  ) {
    final products = state.record;
    final secondary = AppText.support.copyWith(
      color: context.colors.textSecondary,
    );
    if (products == null) {
      return [
        if (state.status == DetailStatus.failed)
          CfNote(
            kind: CfNoteKind.error,
            message: 'Não foi possível carregar os produtos originados.',
            actionLabel: 'Tentar novamente',
            onAction: _cubit.refresh,
          )
        else
          Semantics(label: 'Carregando', child: const CfSkeleton()),
      ];
    }
    return [
      if (products.isEmpty)
        Text(
          'Nenhum produto foi criado a partir desta simulação.',
          style: secondary,
        )
      else
        OriginatedLinks(
          products: products,
          // Para a aba dos produtos.
          onOpen: (id) => context.go(ProductRoutes.product(id)),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final underReview =
        widget.simulation.snapshot.details.status ==
        SimulationStatus.underReview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        CfButton(
          label: underReview ? 'Aprovar e criar produto' : 'Criar produto',
          icon: AppIcons.products,
          variant: CfButtonVariant.secondary,
          onPressed: () => context.push(
            ProductRoutes.fromSimulation(widget.simulation.info.id),
          ),
        ),
        Semantics(
          header: true,
          child: Text(
            'Produtos originados',
            style: AppText.section.copyWith(color: context.colors.text),
          ),
        ),
        BlocBuilder(
          bloc: _cubit,
          builder:
              (context, RecordDetailState<List<OriginatedProduct>> state) =>
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: _products(context, state),
                  ),
        ),
      ],
    );
  }
}
