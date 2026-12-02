import 'dart:math' show max;

import 'format.dart';
import 'models.dart';
import 'store.dart';

class DocRow {
  const DocRow(this.cells, {this.bold = false, this.shaded = false});
  final List<String> cells;
  final bool bold, shaded;
}

/// A report laid out as a plain table, so one renderer (and one CSV exporter)
/// serves every report type.
class ReportDoc {
  const ReportDoc({
    required this.title,
    this.subtitles = const [],
    this.info = const [],
    required this.headers,
    required this.flex,
    this.numeric = const {},
    required this.rows,
    this.approverLabel = 'Noted by:',
    this.minWidth = 640,
  });

  final String title;
  final List<String> subtitles, info, headers;
  final List<double> flex;

  /// Column indexes that are right-aligned.
  final Set<int> numeric;
  final List<DocRow> rows;
  final String approverLabel;
  final double minWidth;

  static const letterhead = [
    'Republic of the Philippines',
    'Province of Cavite',
    'City of Imus',
    'BARANGAY POBLACION II-B',
  ];

  List<List<String>> csvRows(Signatories s) => <List<String>>[
        for (final l in letterhead) [l],
        [title],
        for (final t in subtitles) [t],
        [],
        for (final t in info) [t],
        headers,
        for (final r in rows) r.cells,
        [],
        ['Prepared by:', s.preparedBy, s.preparedTitle],
        [approverLabel, s.approvedBy, s.approvedTitle],
      ];
}

ReportDoc buildReport(ReportRecord r, TreasurerStore s) {
  switch (r.type) {
    case ReportType.monthly:
      return _monthly(r, s);
    case ReportType.procurement:
      return _procurement(r, s);
    case ReportType.devFund:
      return _devFund(r, s);
    case ReportType.utilization:
      return _utilization(r, s);
    case ReportType.inventory:
      return _inventory(r, s);
  }
}

// Itemized Monthly Collection and Disbursement ─────────────────────────────
ReportDoc _monthly(ReportRecord r, TreasurerStore s) {
  final c = s.entriesFor(EntryKind.collection, r.month);
  final d = s.entriesFor(EntryKind.disbursement, r.month);
  final n = max(max(c.length, d.length), 10); // the paper form has blank lines
  final rows = <DocRow>[
    const DocRow(['', 'COLLECTION', '', '', 'DISBURSEMENT', ''],
        bold: true, shaded: true),
  ];
  for (var i = 0; i < n; i++) {
    final a = i < c.length ? c[i] : null;
    final b = i < d.length ? d[i] : null;
    rows.add(DocRow([
      a == null ? '' : fmtDots(a.date),
      a?.particulars ?? '',
      a == null ? '' : money(a.amount),
      b == null ? '' : fmtDots(b.date),
      b?.particulars ?? '',
      b == null ? '' : money(b.amount),
    ]));
  }
  rows.add(DocRow([
    '',
    'TOTAL COLLECTION:',
    money(s.total(EntryKind.collection, month: r.month)),
    '',
    'TOTAL EXPENSES:',
    money(s.total(EntryKind.disbursement, month: r.month)),
  ], bold: true));
  return ReportDoc(
    title: 'ITEMIZED MONTHLY COLLECTION AND DISBURSEMENT',
    subtitles: [
      'For the month of ${monthNames[r.month - 1].toUpperCase()} FY ${r.fiscalYear}'
    ],
    headers: const ['Date', 'Particulars', 'Amount', 'Date', 'Particulars', 'Amount'],
    flex: const [2, 5, 3, 2, 5, 3],
    numeric: const {2, 5},
    rows: rows,
    minWidth: 780,
  );
}

// Annual Procurement Plan (Annex 4) ────────────────────────────────────────
ReportDoc _procurement(ReportRecord r, TreasurerStore s) {
  final rows = <DocRow>[];
  var t = 0.0, q1 = 0.0, q2 = 0.0, q3 = 0.0, q4 = 0.0;
  for (final g in AppGroup.order) {
    final items = s.appItems.where((i) => i.group == g).toList();
    if (items.isEmpty) continue;
    rows.add(DocRow(['', g.toUpperCase(), '', '', '', '', ''],
        bold: true, shaded: true));
    for (final i in items) {
      rows.add(DocRow([
        i.itemNo,
        i.description,
        moneyOrDash(i.total),
        moneyOrDash(i.q1),
        moneyOrDash(i.q2),
        moneyOrDash(i.q3),
        moneyOrDash(i.q4),
      ]));
      t += i.total;
      q1 += i.q1;
      q2 += i.q2;
      q3 += i.q3;
      q4 += i.q4;
    }
  }
  rows.add(DocRow([
    '',
    'TOTAL',
    money(r2(t)),
    money(r2(q1)),
    money(r2(q2)),
    money(r2(q3)),
    money(r2(q4)),
  ], bold: true));
  return ReportDoc(
    title: 'ANNUAL PROCUREMENT PLAN',
    subtitles: ['(FY: ${r.fiscalYear})'],
    info: const ['Name of Barangay: BARANGAY POBLACION II-B'],
    headers: const [
      'Item No.', 'Description', 'Total Cost', '1st Quarter', '2nd Quarter',
      '3rd Quarter', '4th Quarter'
    ],
    flex: const [1, 5, 2, 2, 2, 2, 2],
    numeric: const {2, 3, 4, 5, 6},
    rows: rows,
    approverLabel: 'Approved by:',
    minWidth: 760,
  );
}

// Priorities for Development Projects, 20% component (Annex 3) ─────────────
ReportDoc _devFund(ReportRecord r, TreasurerStore s) {
  var cum = 0.0;
  final list = s.priorities;
  final rows = <DocRow>[];
  for (var i = 0; i < list.length; i++) {
    cum = r2(cum + list[i].cost);
    rows.add(DocRow(
        [list[i].description, '${i + 1}', money(list[i].cost), money(cum)]));
  }
  return ReportDoc(
    title: 'PRIORITIES FOR DEVELOPMENT PROJECTS',
    subtitles: ['(20% COMPONENT OF IRA UTILIZATION)', 'FY ${r.fiscalYear}'],
    info: [
      'NATIONAL TAX ALLOTMENT (NTA) for FY: ${money(s.nta)}',
      'x 20%: ${money(s.devFundAllotment)}',
    ],
    headers: const [
      'Priority Development Projects Funded by the 20% of IRA',
      'Rank',
      'Project Cost',
      'Cumulative Total',
    ],
    flex: const [6, 1, 2, 2],
    numeric: const {2, 3},
    rows: rows,
    approverLabel: 'Approved by:',
    minWidth: 560,
  );
}

// Statement of Appropriations and Disbursements ────────────────────────────
ReportDoc _utilization(ReportRecord r, TreasurerStore s) {
  final end = monthEnd(r.fiscalYear, r.month);
  String pct(double a, double b) =>
      a > 0 ? '${(b / a * 100).toStringAsFixed(1)}%' : '-';

  final rows = <DocRow>[];
  void section(String caption, List<String> cols, List<String> groups) {
    rows.add(DocRow(['', caption, ...cols], bold: true, shaded: true));
    var ta = 0.0, tb = 0.0;
    for (final g in groups) {
      final lines = s.budgetLines
          .where((l) =>
              l.group == g &&
              (l.appropriation > 0 || s.actual(l, through: end) > 0))
          .toList();
      if (lines.isEmpty) continue;
      final ga = r2(lines.fold(0.0, (x, l) => x + l.appropriation));
      final gb = r2(lines.fold(0.0, (x, l) => x + s.actual(l, through: end)));
      rows.add(DocRow(
          ['', g, money(ga), money(gb), money(r2(ga - gb)), pct(ga, gb)],
          bold: true));
      for (final l in lines) {
        final a = s.actual(l, through: end);
        rows.add(DocRow([
          l.code,
          l.name,
          moneyOrDash(l.appropriation),
          moneyOrDash(a),
          money(r2(l.appropriation - a)),
          pct(l.appropriation, a),
        ]));
      }
      ta += ga;
      tb += gb;
    }
    rows.add(DocRow(
        ['', 'TOTAL', money(r2(ta)), money(r2(tb)), money(r2(ta - tb)), pct(ta, tb)],
        bold: true));
  }

  section('RECEIPTS', ['Estimate', 'Collected', 'Uncollected', '% Collected'],
      [BudgetGroup.receipts]);
  section('EXPENDITURES', ['Appropriation', 'Disbursed', 'Balance', '% Used'], [
    BudgetGroup.ps,
    BudgetGroup.mooe,
    BudgetGroup.fe,
    BudgetGroup.co,
    BudgetGroup.spa,
  ]);

  final remitted = r2(s.budgetLines
      .where((l) => l.isPassThrough)
      .fold(0.0, (x, l) => x + s.actual(l, through: end)));
  final noAccount = r2(s.ledger
      .where((e) =>
          e.kind == EntryKind.disbursement &&
          e.unclassified &&
          e.date.year == r.fiscalYear &&
          !e.date.isAfter(end))
      .fold(0.0, (x, e) => x + e.amount));
  if (remitted > 0) {
    rows.add(DocRow(['', 'Remittances (outside the budget)', '', money(remitted), '', '']));
  }
  if (noAccount > 0) {
    rows.add(DocRow(['', 'Disbursements with no account yet', '', money(noAccount), '', '']));
  }

  return ReportDoc(
    title: 'STATEMENT OF APPROPRIATIONS AND DISBURSEMENTS',
    subtitles: ['FY ${r.fiscalYear}, as of ${fmtDate(end)}'],
    headers: const ['Code', 'Particulars', 'Budget', 'Actual', 'Balance', '% Used'],
    flex: const [2, 6, 2, 2, 2, 1],
    numeric: const {2, 3, 4, 5},
    rows: rows,
    minWidth: 760,
  );
}

// Inventory of Barangay Property ───────────────────────────────────────────
ReportDoc _inventory(ReportRecord r, TreasurerStore s) {
  final items = List<InventoryItem>.of(s.activeInventory)
    ..sort((a, b) => a.id.compareTo(b.id));
  final rows = [
    for (final i in items)
      DocRow([
        i.id,
        i.name,
        i.category,
        '${i.quantity} ${i.unit}'.trim(),
        moneyOrDash(i.unitCost),
        moneyOrDash(i.totalCost),
        i.location,
        i.condition,
      ]),
    DocRow([
      '',
      'TOTAL',
      '',
      '',
      '',
      money(r2(items.fold(0.0, (x, i) => x + i.totalCost))),
      '',
      '',
    ], bold: true),
  ];
  return ReportDoc(
    title: 'INVENTORY OF BARANGAY PROPERTY',
    subtitles: ['As of ${fmtDate(DateTime.now())}'],
    headers: const [
      'ID', 'Item', 'Category', 'Qty', 'Unit Cost', 'Total Cost', 'Location',
      'Condition'
    ],
    flex: const [2, 4, 3, 2, 2, 2, 3, 2],
    numeric: const {4, 5},
    rows: rows,
    minWidth: 820,
  );
}
