/// O que as seções recebem: o estado, os controladores e as ações da página.
library;

import 'package:flutter/material.dart';

import '../../../../shared/fields/decimal_field_controller.dart';
import 'simulation_form_cubit.dart';
import 'simulation_values.dart';

typedef TextSlot = ({TextEditingController controller, FocusNode focus});

final class FormView {
  const FormView({
    required this.cubit,
    required this.state,
    required this.text,
    required this.number,
    required this.anchor,
    required this.focusOf,
    required this.errorFor,
    required this.typed,
    required this.open,
  });

  final SimulationFormCubit cubit;
  final SimulationFormState state;

  /// Controlador de um campo de texto.
  final TextEditingController Function(String field) text;

  /// Controlador de um campo numérico.
  final DecimalFieldController Function(String field, {int decimals}) number;

  /// Para rolar até um campo que não é de digitar.
  final Key Function(String field) anchor;
  final FocusNode Function(String field) focusOf;
  final String? Function(String field) errorFor;

  /// A pessoa digitou em [field]: os valores mudam.
  final void Function(String field, String text, SimulationValues values) typed;

  /// Abre um cadastro por cima e, na volta, relê.
  final Future<void> Function(String path) open;

  SimulationValues get values => state.values;
}
