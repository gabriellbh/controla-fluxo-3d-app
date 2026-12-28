import 'package:flutter/material.dart';

import '../materials_area.dart';

class RollDetailPage extends StatelessWidget {
  const RollDetailPage({required this.deps, required this.id, super.key});

  final MaterialsDeps deps;
  final String id;

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar());
}
