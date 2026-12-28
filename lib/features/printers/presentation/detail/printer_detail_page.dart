import 'package:flutter/material.dart';

import '../printers_area.dart';

class PrinterDetailPage extends StatelessWidget {
  const PrinterDetailPage({required this.deps, required this.id, super.key});

  final PrintersDeps deps;
  final String id;

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar());
}
