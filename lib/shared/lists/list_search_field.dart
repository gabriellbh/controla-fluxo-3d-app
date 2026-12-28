import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../components/components.dart';
import 'paged_list_cubit.dart';

/// Busca ligada à lista: esvazia junto quando os filtros são limpos.
class ListSearchField<T, F extends ListFilters> extends StatefulWidget {
  const ListSearchField({required this.cubit, required this.hint, super.key});

  final PagedListCubit<T, F> cubit;
  final String hint;

  @override
  State<ListSearchField<T, F>> createState() => _ListSearchFieldState<T, F>();
}

class _ListSearchFieldState<T, F extends ListFilters>
    extends State<ListSearchField<T, F>> {
  late final _text = TextEditingController(text: widget.cubit.state.search);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<PagedListCubit<T, F>, PagedListState<T, F>>(
        bloc: widget.cubit,
        listenWhen: (before, after) =>
            before.search.isNotEmpty && after.search.isEmpty,
        listener: (context, state) => _text.clear(),
        child: CfSearchField(
          hint: widget.hint,
          controller: _text,
          onChanged: widget.cubit.search,
        ),
      );
}
