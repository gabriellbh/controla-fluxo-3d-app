import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/theme/app_dimens.dart';
import '../../app/theme/app_icons.dart';
import '../components/components.dart';
import 'missing_record.dart';
import 'record_detail_cubit.dart';

/// Lê o que o formulário precisa e só então o abre. Depois de aberto, nada
/// relê por baixo do que foi digitado.
class FormLoader<T> extends StatefulWidget {
  const FormLoader({
    required this.load,
    required this.builder,
    required this.errorTitle,
    required this.missingTitle,
    required this.backLabel,
    required this.onBack,
    super.key,
  });

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final String errorTitle;
  final String missingTitle;
  final String backLabel;
  final VoidCallback onBack;

  @override
  State<FormLoader<T>> createState() => _FormLoaderState<T>();
}

class _FormLoaderState<T> extends State<FormLoader<T>> {
  late final _cubit = RecordDetailCubit<T>(read: widget.load, id: '')
    ..refresh();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder(
    bloc: _cubit,
    builder: (context, RecordDetailState<T> state) {
      if (state.status == DetailStatus.missing) {
        return MissingRecordScreen(
          title: widget.missingTitle,
          backLabel: widget.backLabel,
          onBack: widget.onBack,
        );
      }
      final data = state.record;
      if (data != null) return widget.builder(context, data);
      return Scaffold(
        appBar: AppBar(leading: const CloseButton()),
        body: state.status == DetailStatus.failed
            ? SingleChildScrollView(
                child: CfEmptyState(
                  icon: AppIcons.error,
                  title: widget.errorTitle,
                  message: 'Verifique sua conexão e tente de novo.',
                  actions: [
                    CfButton(
                      label: 'Tentar novamente',
                      onPressed: _cubit.refresh,
                    ),
                  ],
                ),
              )
            : Semantics(
                label: 'Carregando',
                child: const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    spacing: AppSpacing.lg,
                    children: [
                      CfSkeleton(height: AppSizes.control),
                      CfSkeleton(height: AppSizes.control),
                      CfSkeleton(height: AppSizes.control),
                    ],
                  ),
                ),
              ),
      );
    },
  );
}
