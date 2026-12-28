/// Formulários abertos. Quem tem um se inscreve ao abrir e fecha ao sair:
/// decide se a sessão expirada pede a senha na tela e se sair pede
/// confirmação.
final class OpenForms {
  final _forms = <FormHandle>{};

  FormHandle register({required bool Function() isDirty}) {
    final handle = FormHandle._(this, isDirty);
    _forms.add(handle);
    return handle;
  }

  bool get hasOpen => _forms.isNotEmpty;

  bool get hasDirty => _forms.any((form) => form._isDirty());
}

final class FormHandle {
  FormHandle._(this._registry, this._isDirty);

  final OpenForms _registry;
  final bool Function() _isDirty;

  void close() => _registry._forms.remove(this);
}
