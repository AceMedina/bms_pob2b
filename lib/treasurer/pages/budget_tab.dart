import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

const _flex = [5, 2, 2, 2, 2];

/// Appropriation versus what has actually been collected / disbursed, by
/// budget line (FY 2026 column of Form 1).
class BudgetTab extends StatelessWidget {
  const BudgetTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final expenseLines =
            store.budgetLines.where((l) => !l.isIncome && !l.isPassThrough);
        final approp = store.totalAppropriation;
        final spent = r2(expenseLines.fold(0.0, (s, l) => s + store.actual(l)));
        final pct = approp > 0 ? spent / approp * 100 : 0.0;

        final groups = <Widget>[];
        for (final g in BudgetGroup.order) {
          final lines = store.budgetLines
              .where((l) =>
                  l.group == g && (l.appropriation > 0 || store.actual(l) > 0))
              .toList();
          if (lines.isEmpty) continue;
          groups.add(_Group(group: g, lines: lines));
          groups.add(const SizedBox(height: 14));
        }

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatGrid(items: [
                StatItem('Total appropriation', peso(approp)),
                StatItem('Disbursed against budget', peso(spent),
                    sub: '${pct.toStringAsFixed(1)}% used'),
                StatItem('Remaining', peso(r2(approp - spent)),
                    color: AppColors.forest),
                StatItem('No account yet', peso(store.unclassifiedDisbursed),
                    sub: '${store.unclassifiedCount} entries',
                    color: store.unclassifiedCount > 0
                        ? AppColors.warn
                        : AppColors.navy),
              ]),
              const SizedBox(height: 14),
              ...groups,
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Lines with no appropriation and no activity are hidden. '
                  'Entries without an account are not counted against any line.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.group, required this.lines});
  final String group;
  final List<BudgetLine> lines;

  @override
  Widget build(BuildContext context) {
    final income = group == BudgetGroup.receipts;
    final pass = group == BudgetGroup.remit;
    final captions = income
        ? ['Estimate', 'Collected', 'Uncollected']
        : pass
            ? ['', 'Remitted', '']
            : ['Appropriation', 'Disbursed', 'Balance'];
    final totalA = r2(lines.fold(0.0, (s, l) => s + l.appropriation));
    final totalB = r2(lines.fold(0.0, (s, l) => s + store.actual(l)));

    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 700;
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              color: AppColors.navyBg,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: wide
                  ? Row(children: [
                      Expanded(
                          flex: _flex[0],
                          child: Text(group.toUpperCase(),
                              style: const TextStyle(
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5))),
                      for (var i = 0; i < 3; i++)
                        Expanded(
                            flex: _flex[i + 1],
                            child: Text(captions[i],
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600))),
                      const Expanded(flex: 2, child: SizedBox()),
                    ])
                  : Text(group.toUpperCase(),
                      style: const TextStyle(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5)),
            ),
            for (final l in lines) _LineRow(line: l, wide: wide, captions: captions),
            Container(
              color: const Color(0xFFFAFAFA),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: wide
                  ? Row(children: [
                      Expanded(
                          flex: _flex[0],
                          child: const Text('Total',
                              style: TextStyle(fontWeight: FontWeight.w800))),
                      Expanded(
                          flex: _flex[1],
                          child: pass
                              ? const SizedBox()
                              : Amount(totalA, bold: true)),
                      Expanded(
                          flex: _flex[2], child: Amount(totalB, bold: true)),
                      Expanded(
                          flex: _flex[3],
                          child: pass
                              ? const SizedBox()
                              : Amount(r2(totalA - totalB), bold: true)),
                      const Expanded(flex: 2, child: SizedBox()),
                    ])
                  : Text(
                      pass
                          ? 'Total remitted ${peso(totalB)}'
                          : 'Total  ${money(totalA)}  ·  ${money(totalB)}  ·  ${money(r2(totalA - totalB))}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 12.5)),
            ),
          ],
        ),
      );
    });
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow(
      {required this.line, required this.wide, required this.captions});
  final BudgetLine line;
  final bool wide;
  final List<String> captions;

  @override
  Widget build(BuildContext context) {
    final actual = store.actual(line);
    final balance = r2(line.appropriation - actual);
    final over = !line.isIncome && !line.isPassThrough && balance < -0.005;
    final pct = line.appropriation > 0
        ? (actual / line.appropriation).clamp(0.0, 1.0)
        : (actual > 0 ? 1.0 : 0.0);

    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(line.name,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        if (line.code.isNotEmpty)
          Text(line.code,
              style: const TextStyle(color: AppColors.muted, fontSize: 11)),
      ],
    );
    final negColor = over ? AppColors.danger : null;
    final bar = ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: pct,
        minHeight: 6,
        backgroundColor: AppColors.border,
        color: over ? AppColors.danger : AppColors.navy,
      ),
    );

    if (wide) {
      return Container(
        decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border))),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          Expanded(flex: _flex[0], child: name),
          Expanded(
              flex: _flex[1],
              child: line.isPassThrough
                  ? const SizedBox()
                  : Amount(line.appropriation, dash: true)),
          Expanded(flex: _flex[2], child: Amount(actual, dash: true)),
          Expanded(
              flex: _flex[3],
              child: line.isPassThrough
                  ? const SizedBox()
                  : Amount(balance, color: negColor, bold: over)),
          Expanded(
              flex: 2,
              child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: line.isPassThrough ? const SizedBox() : bar)),
        ]),
      );
    }

    return Container(
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border))),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: name),
            if (over) const Pill.danger('Over budget'),
          ]),
          const SizedBox(height: 6),
          Text(
            line.isPassThrough
                ? 'Remitted ${peso(actual)}'
                : '${captions[0]} ${money(line.appropriation)}  ·  '
                    '${captions[1]} ${money(actual)}  ·  '
                    '${captions[2]} ${money(balance)}',
            style: TextStyle(
                fontSize: 12, color: over ? AppColors.danger : AppColors.muted),
          ),
          if (!line.isPassThrough) ...[const SizedBox(height: 6), bar],
        ],
      ),
    );
  }
}
