/// Cliente dos testes de contrato: só o Supabase **local** e a conta de teste.
library;

import 'dart:convert';
import 'dart:io';

import 'package:controla_fluxo_3d/infrastructure/http/timeout_client.dart';
import 'package:controla_fluxo_3d/infrastructure/supabase/supabase_module.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _config(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Future<SupabaseClient> contractClient() async {
  final env = _config('config/dev.json');
  final url = env['SUPABASE_URL'] as String;
  // Teste nunca toca a produção.
  expect(Uri.parse(url).host, anyOf('127.0.0.1', 'localhost'));

  final client = buildSupabaseClient(
    url: url,
    publishableKey: env['SUPABASE_PUBLISHABLE_KEY'] as String,
    httpClient: TimeoutClient(http.Client()),
  );
  final account = _config('config/contract.json');
  await client.auth.signInWithPassword(
    email: account['email'] as String,
    password: account['password'] as String,
  );
  return client;
}

Matcher throwsCode(Object code) =>
    throwsA(isA<Object>().having((e) => '$e', 'code', 'AppError($code)'));

/// Simulação mínima, só para deixar um registro "em uso". Apagar no fim.
Future<String> createSimulation(
  SupabaseClient client, {
  required String materialType,
  String? roll,
  String? printer,
  String? channel,
}) async {
  // Sem registro pedido, o mais antigo: um de outro teste pode sumir no meio.
  final printerId =
      printer ??
      (await client
          .from('printers')
          .select('id')
          .order('created_at', ascending: true)
          .limit(1)
          .single())['id'];
  final sales = await client
      .from('sales_channels')
      .select('id, name')
      .match(channel == null ? <String, Object>{} : {'id': channel})
      .order('created_at', ascending: true)
      .limit(1)
      .single();
  return await client.rpc<String>(
    'create_simulation',
    params: {
      'p_simulation': {
        'name': 'contract',
        'status': 'under_review',
        'printer_id': printerId,
        'printer_name': 'contract',
        'sales_channel_id': sales['id'],
        'sales_channel_name': sales['name'],
        'pieces': 4,
        'print_minutes': 90,
        'average_power_w': '80.00',
        'energy_tariff': '0.950000',
        'printer_price': '2000.00',
        'printer_lifespan_hours': 5000,
        'maintenance_cost_per_hour': '0.3',
        'maintenance_source': 'printer',
        'preparation_minutes': 10,
        'finishing_minutes': 0,
        'assembly_minutes': 0,
        'labor_cost_per_hour': '20.00',
        'failure_rate_percent': '10.00',
        'packaging_per_piece': '0.50',
        'extra_costs': '1.00',
        'commission_percent': '10.00',
        'tax_percent': '6.00',
        'fixed_fee': '0.00',
        'price_mode': 'margin',
        'margin_percent': '30.00',
        'rules_version': 1,
        'material_cost': '10',
        'energy_cost': '1',
        'depreciation_cost': '2',
        'maintenance_cost': '1',
        'failure_reserve_cost': '1',
        'labor_cost': '2',
        'packaging_cost': '2',
        'extras_cost': '1',
        'total_cost': '20',
        'unit_cost': '5',
        'total_weight_g': '100',
        'energy_kwh': '0.12',
        'cost_per_gram': '0.2',
        'cost_per_hour': '13.33',
        'minimum_price': '5.96',
        'suggested_price': '9.26',
        'unit_fees': '1.48',
        'unit_profit': '2.78',
        'net_margin_percent': '30.02',
      },
      'p_materials': [
        {
          'material_type_id': materialType,
          'material_name': 'contract',
          'filament_roll_id': roll,
          'roll_label': roll == null ? null : 'contract',
          'weight_g': '60.00',
          'cost_per_kg': '120',
        },
      ],
    },
  );
}
