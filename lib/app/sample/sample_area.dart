import '../../core/open_forms.dart';
import '../../core/records.dart';
import '../../shared/forms/record_form_cubit.dart';
import '../area_routes.dart';
import '../areas.dart';
import '../theme/app_icons.dart';
import 'sample_form_page.dart';
import 'sample_page.dart';
import 'sample_repository.dart';

/// Área do formulário de amostra, só no desenvolvimento.
AppArea sampleArea(OpenForms forms, {SampleRepository? repository}) {
  const path = '/dev/sample';
  final sample = repository ?? SampleRepository(RecordChanges());
  SampleFormPage form([(SampleValues, RecordTarget)? original]) =>
      SampleFormPage(
        repository: sample,
        forms: forms,
        listPath: path,
        original: original,
      );
  return AppArea(
    path: path,
    label: 'Formulário de amostra',
    icon: AppIcons.adjusted,
    place: AreaPlace.more,
    builder: (context) => SamplePage(repository: sample, path: path),
    routes: (root) => [
      formRoute(root, path: 'new', builder: (context, state) => form()),
      formRoute(
        root,
        path: 'edit',
        builder: (context, state) =>
            form(state.extra as (SampleValues, RecordTarget)?),
      ),
    ],
  );
}
