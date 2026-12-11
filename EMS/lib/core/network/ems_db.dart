import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:ems/core/config/db_config.dart';

/// Talks to Turso over HTTPS (SQL over HTTP). Works on mobile, web and desktop with no native package.
class EmsDb {
  EmsDb._();
  static final EmsDb instance = EmsDb._();

  Uri get _endpoint {
    final base = dbUrl
        .replaceFirst('libsql://', 'https://')
        .replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base/v2/pipeline');
  }

  Map<String, dynamic> _arg(Object? v) {
    if (v == null) return {'type': 'null'};
    if (v is bool) return {'type': 'integer', 'value': v ? '1' : '0'};
    if (v is int) return {'type': 'integer', 'value': v.toString()};
    if (v is double) return {'type': 'float', 'value': v};
    return {'type': 'text', 'value': v.toString()};
  }

  dynamic _val(Map<String, dynamic> cell) {
    switch (cell['type']) {
      case 'null':
        return null;
      case 'integer':
        return int.parse(cell['value'].toString());
      case 'float':
        return (cell['value'] as num).toDouble();
      default:
        return cell['value'];
    }
  }


  Future<List<Map<String, dynamic>>> query(String sql,
      [List<Object?> args = const []]) async {
    final res = await http.post(
      _endpoint,
      headers: {
        'Authorization': 'Bearer $dbToken',
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: jsonEncode({
        'requests': [
          {
            'type': 'execute',
            'stmt': {'sql': sql, 'args': args.map(_arg).toList()},
          },
          {'type': 'close'},
        ],
      }),
    );

    if (res.statusCode != 200) {
      throw Exception('Turso error ${res.statusCode}: ${res.body}');
    }

    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final first = (data['results'] as List).first as Map<String, dynamic>;
    if (first['type'] == 'error') {
      throw Exception(first['error']['message']);
    }

    final result = first['response']['result'] as Map<String, dynamic>;
    final cols =
        (result['cols'] as List).map((c) => c['name'].toString()).toList();

    return (result['rows'] as List).map<Map<String, dynamic>>((row) {
      final r = <String, dynamic>{};
      final cells = row as List;
      for (var i = 0; i < cols.length; i++) {
        r[cols[i]] = _val(cells[i] as Map<String, dynamic>);
      }
      return r;
    }).toList();
  }



}
