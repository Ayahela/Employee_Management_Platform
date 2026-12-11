import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/turso_config.dart';

/// Turso/libSQL HTTP client, following the employee-app connection pattern.
class EmsDb {
  EmsDb._();
  static final EmsDb instance = EmsDb._();
  Uri get _endpoint {
    if (!TursoConfig.configured) throw StateError('Turso is not configured. Set dbToken in lib/core/config/db_config.dart.');
    final base = TursoConfig.databaseUrl.replaceFirst('libsql://', 'https://').replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base/v2/pipeline');
  }

  Map<String, dynamic> _arg(Object? value) {
    if (value == null) return {'type': 'null'};
    if (value is bool) return {'type': 'integer', 'value': value ? '1' : '0'};
    if (value is int) return {'type': 'integer', 'value': value.toString()};
    if (value is num) return {'type': 'float', 'value': value};
    return {'type': 'text', 'value': value.toString()};
  }

  dynamic _value(Map<String, dynamic> cell) => switch (cell['type']) {
    'null' => null,
    'integer' => int.tryParse('${cell['value']}') ?? 0,
    'float' => (num.tryParse('${cell['value']}') ?? 0).toDouble(),
    _ => cell['value'],
  };

  Future<List<Map<String, dynamic>>> query(String sql, [List<Object?> args = const []]) async {
    final response = await http.post(_endpoint,
      headers: {'Authorization': 'Bearer ${TursoConfig.authToken}', 'Content-Type': 'application/json; charset=utf-8'},
      body: jsonEncode({'requests': [
        {'type': 'execute', 'stmt': {'sql': sql, 'args': args.map(_arg).toList()}},
        {'type': 'close'},
      ]}),
    );
    if (response.statusCode != 200) throw Exception('Turso error ${response.statusCode}: ${response.body}');
    final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final first = (body['results'] as List).first as Map<String, dynamic>;
    if (first['type'] == 'error') throw Exception(first['error']?['message'] ?? 'Unknown Turso query error');
    final result = first['response']['result'] as Map<String, dynamic>;
    final columns = (result['cols'] as List).map((c) => '${c['name']}').toList();
    return (result['rows'] as List).map<Map<String, dynamic>>((row) {
      final cells = row as List;
      return {for (var i = 0; i < columns.length; i++) columns[i]: _value(cells[i] as Map<String, dynamic>)};
    }).toList();
  }
}
