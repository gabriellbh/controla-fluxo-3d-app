// PM1: o decimal vai e volta exato, por tabela e por função.
//
// Preparo, com o Supabase local do repositório web no ar:
//   1. config/dev.json apontando para 127.0.0.1;
//   2. test/contract/create_test_user.sh
// Rodar: flutter test --tags contract
@Tags(['contract'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:controla_fluxo_3d/infrastructure/http/timeout_client.dart';
import 'package:controla_fluxo_3d/infrastructure/supabase/supabase_module.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _config(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

/// Mais dígitos do que o ponto flutuante de 64 bits guarda (15 a 17).
const _small = '10.202105';
const _large = '123456789012.123456';
const _unbounded = '123456789012.1234567890123';

void main() {
  late SupabaseClient client;
  final cleanup = <Future<void> Function()>[];
  final name = 'contract-${Random().nextInt(1 << 32)}';

  setUpAll(() async {
    final env = _config('config/dev.json');
    final url = env['SUPABASE_URL'] as String;
    // Teste nunca toca a produção.
    expect(Uri.parse(url).host, anyOf('127.0.0.1', 'localhost'));

    client = buildSupabaseClient(
      url: url,
      publishableKey: env['SUPABASE_PUBLISHABLE_KEY'] as String,
      httpClient: TimeoutClient(http.Client()),
    );
    final account = _config('config/contract.json');
    await client.auth.signInWithPassword(
      email: account['email'] as String,
      password: account['password'] as String,
    );
  });

  tearDownAll(() async {
    // Na ordem inversa da criação, para respeitar as referências.
    for (final undo in cleanup.reversed) {
      await undo();
    }
    await client.dispose();
  });

  Future<String> insert(String table, Map<String, Object?> row) async {
    final created = await client.from(table).insert(row).select('id').single();
    final id = created['id'] as String;
    cleanup.add(() => client.from(table).delete().eq('id', id));
    return id;
  }

  for (final value in [_small, _large]) {
    test('CA-M001-02: $value por tabela', () async {
      final id = await insert('material_types', {
        'name': '$name-$value',
        'default_cost_per_kg': value,
      });

      final row = await client
          .from('material_types')
          .select('default_cost_per_kg::text')
          .eq('id', id)
          .single();
      final expected = value.padRight(value.indexOf('.') + 7, '0');
      expect(row['default_cost_per_kg'], expected);

      // Regravar o que foi lido não muda nada.
      await client.from('material_types').update(row).eq('id', id);
      final again = await client
          .from('material_types')
          .select('default_cost_per_kg::text')
          .eq('id', id)
          .single();
      expect(again, row);
    });
  }

  test('CA-M001-02: parâmetro de função (create_printer)', () async {
    final id = await client.rpc<String>(
      'create_printer',
      params: {
        'p_name': '$name-printer',
        'p_purchase_price': '9999999999.99',
        'p_maintenance_cost_per_hour': '123456.1234',
      },
    );
    cleanup.add(() => client.from('printers').delete().eq('id', id));

    final row = await client
        .from('printers')
        .select('purchase_price::text,maintenance_cost_per_hour::text')
        .eq('id', id)
        .single();
    expect(row, {
      'purchase_price': '9999999999.99',
      'maintenance_cost_per_hour': '123456.1234',
    });
  });

  test('CA-M001-02: retorno de função com ::text, ordem, intervalo e '
      'contagem (report_sold_items)', () async {
    final channel = await insert('sales_channels', {'name': '$name-channel'});
    final product = await client.rpc<String>(
      'create_product',
      params: {
        'p_product': {
          'name': '$name-product',
          'cost_origin': 'manual',
          'unit_cost': _unbounded,
          'sale_price': '10.00',
          'sales_channel_id': channel,
          'sales_channel_name': '$name-channel',
          'commission_percent': '0',
          'tax_percent': '0',
          'fixed_fee': '0',
        },
        'p_materials': <Object>[],
      },
    );
    cleanup.add(() => client.from('products').delete().eq('id', product));

    Map<String, Object> item(String suggested) => {
      'product_id': product,
      'product_name': '$name-product',
      'quantity': 1,
      'unit_price': '10.00',
      'unit_cost': _unbounded,
      'list_price': '10.00',
      'suggested_price': suggested,
      'estimated_unit_profit': '9',
      'gross': '10.00',
      'discount': '0',
      'net': '10.00',
      'commission': '0',
      'tax': '0',
      'fixed_fee_total': '0',
      'product_cost': '1.00',
      'extra_packaging': '0',
      'shipping': '0',
      'profit': '9.00',
    };

    // Data passada: concluída não aceita data futura.
    const day = '2020-01-15';
    final sale = await client.rpc<String>(
      'create_sale',
      params: {
        'p_sale': {
          'sold_on': day,
          'status': 'completed',
          'sales_channel_id': channel,
          'sales_channel_name': '$name-channel',
          'commission_percent': '0',
          'tax_percent': '0',
          'fixed_fee': '0',
          'units': 2,
          'gross': '20.00',
          'discount': '0',
          'net': '20.00',
          'commission': '0',
          'tax': '0',
          'fixed_fee_total': '0',
          'product_cost': '2.00',
          'extra_packaging': '0',
          'shipping': '0',
          'profit': '18.00',
        },
        'p_items': [item(_small), item(_unbounded)],
      },
    );
    // Concluída não se exclui: cancela e então exclui.
    cleanup.add(() async {
      await client.from('sales').update({'status': 'cancelled'}).eq('id', sale);
      await client.from('sales').delete().eq('id', sale);
    });

    Future<PostgrestResponse<List<Map<String, dynamic>>>> read(int index) =>
        client
            .rpc<List<Map<String, dynamic>>>(
              'report_sold_items',
              params: {'p_from': day, 'p_to': day, 'p_channel': channel},
            )
            .select('item_position,suggested_price::text')
            .order('item_position', ascending: false)
            .range(index, index)
            .count(CountOption.exact);

    final first = await read(0);
    expect(first.count, 2);
    expect(first.data, [
      {'item_position': 2, 'suggested_price': _unbounded},
    ]);
    expect((await read(1)).data, [
      {'item_position': 1, 'suggested_price': _small},
    ]);
  });
}
