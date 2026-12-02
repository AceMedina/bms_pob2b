const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December',
];

String _two(int n) => n.toString().padLeft(2, '0');

/// 1234567.5 -> "1,234,567.50"
String money(double v) {
  final s = v.abs().toStringAsFixed(2);
  final neg = v < 0 && s != '0.00';
  final parts = s.split('.');
  final ip = parts[0];
  final buf = StringBuffer();
  for (var i = 0; i < ip.length; i++) {
    if (i > 0 && (ip.length - i) % 3 == 0) buf.write(',');
    buf.write(ip[i]);
  }
  return '${neg ? '-' : ''}$buf.${parts[1]}';
}

String peso(double v) => '₱${money(v)}';

/// Zero shows as "-" like the paper forms.
String moneyOrDash(double v) => v.abs() < 0.005 ? '-' : money(v);

/// Round to centavos so repeated sums do not drift.
double r2(double v) => (v * 100).roundToDouble() / 100;

/// "October 1, 2026"
String fmtDate(DateTime d) => '${monthNames[d.month - 1]} ${d.day}, ${d.year}';

/// "Oct 1, 2026"
String fmtShort(DateTime d) =>
    '${monthNames[d.month - 1].substring(0, 3)} ${d.day}, ${d.year}';

/// "10.01.2026" (as written on the paper forms)
String fmtDots(DateTime d) => '${_two(d.month)}.${_two(d.day)}.${d.year}';

DateTime monthEnd(int year, int month) => DateTime(year, month + 1, 0);

/// Accepts "1,234.50", "₱1234.5"; returns null when empty or invalid.
double? parseMoney(String? s) {
  if (s == null) return null;
  final t = s.replaceAll(RegExp(r'[₱,\s]'), '');
  if (t.isEmpty) return null;
  return double.tryParse(t);
}

String csvCell(String s) {
  if (s.contains(',') || s.contains('"') || s.contains('\n')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

String toCsv(List<List<String>> rows) =>
    rows.map((r) => r.map(csvCell).join(',')).join('\r\n');
