/// Converts rows to CSV text. Cells starting with =, +, or @ get a leading
/// quote so spreadsheet applications do not execute them as formulas.
String toCsv(List<List<String>> rows) {
  String cell(String v) {
    final safe = v.isNotEmpty && '=+@'.contains(v[0]) ? "'$v" : v;
    return safe.contains(',') || safe.contains('"') || safe.contains('\n')
        ? '"${safe.replaceAll('"', '""')}"'
        : safe;
  }

  return rows.map((r) => r.map(cell).join(',')).join('\r\n');
}

String money(num value) {
  final digits = value.round().abs().toString();
  final out = StringBuffer(value < 0 ? '-\$' : '\$');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}
