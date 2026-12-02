import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../nav.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key, required this.onGo});
  final ValueChanged<NavItem> onGo;

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Overview',
      child: StoreGate(builder: (context) => _Body(onGo: onGo)),
    );
  }
}

class _Todo {
  const _Todo(this.icon, this.text, this.target, {this.danger = false});
  final IconData icon;
  final String text;
  final NavItem target;
  final bool danger;
}

class _Body extends StatelessWidget {
  const _Body({required this.onGo});
  final ValueChanged<NavItem> onGo;

  @override
  Widget build(BuildContext context) {
    final collected = store.total(EntryKind.collection);
    final disbursed = store.total(EntryKind.disbursement);
    final appropriation = store.totalAppropriation;
    final pct = appropriation > 0 ? disbursed / appropriation * 100 : 0.0;

    final todos = <_Todo>[
      if (store.unclassifiedCount > 0)
        _Todo(
            Icons.error_outline,
            '${store.unclassifiedCount} cash book '
            '${store.unclassifiedCount == 1 ? 'entry has' : 'entries have'} no account yet '
            '(${peso(store.unclassifiedDisbursed)} disbursed)',
            NavItem.accounting),
      if (store.overspentLines.isNotEmpty)
        _Todo(
            Icons.warning_amber_outlined,
            '${store.overspentLines.length} budget '
            '${store.overspentLines.length == 1 ? 'line is' : 'lines are'} over appropriation',
            NavItem.accounting,
            danger: true),
      if (store.reportsPending > 0)
        _Todo(
            Icons.edit_note,
            '${store.reportsPending} '
            '${store.reportsPending == 1 ? 'report is' : 'reports are'} still a draft or waiting for signature',
            NavItem.reports),
      if (store.inventoryNeedingAttention > 0)
        _Todo(
            Icons.build_outlined,
            '${store.inventoryNeedingAttention} inventory '
            '${store.inventoryNeedingAttention == 1 ? 'item is' : 'items are'} in poor or unserviceable condition',
            NavItem.inventory),
    ];

    final recent = List<LedgerEntry>.of(store.ledger)
      ..sort((a, b) {
        final c = b.date.compareTo(a.date);
        return c != 0 ? c : b.id.compareTo(a.id);
      });

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatGrid(items: [
            StatItem('Estimated receipts FY ${TreasurerStore.fiscalYear}',
                peso(store.totalEstimatedReceipts)),
            StatItem('Collected to date', peso(collected),
                color: AppColors.forest),
            StatItem('Appropriation', peso(appropriation)),
            StatItem('Disbursed to date', peso(disbursed),
                sub: '${pct.toStringAsFixed(1)}% of appropriation'),
          ]),
          const SizedBox(height: 16),
          const _SectionTitle('Needs attention'),
          WhiteCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: todos.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Nothing needs attention right now.',
                        style: TextStyle(color: AppColors.muted)),
                  )
                : Column(children: [
                    for (final t in todos)
                      ListTile(
                        dense: true,
                        leading: Icon(t.icon,
                            color: t.danger ? AppColors.danger : AppColors.warn),
                        title: Text(t.text, style: const TextStyle(fontSize: 13)),
                        trailing: TextButton(
                            onPressed: () => onGo(t.target),
                            child: const Text('Open')),
                      ),
                  ]),
          ),
          const SizedBox(height: 16),
          const _SectionTitle('Recent transactions'),
          WhiteCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: recent.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('No transactions recorded yet.',
                        style: TextStyle(color: AppColors.muted)),
                  )
                : Column(children: [
                    for (final e in recent.take(6))
                      ListTile(
                        dense: true,
                        leading: Icon(
                          e.kind == EntryKind.collection
                              ? Icons.call_received
                              : Icons.call_made,
                          size: 18,
                          color: e.kind == EntryKind.collection
                              ? AppColors.forest
                              : AppColors.navy,
                        ),
                        title: Text(e.particulars,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13)),
                        subtitle: Text(fmtShort(e.date),
                            style: const TextStyle(fontSize: 11)),
                        trailing: Text(
                          peso(e.amount),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: e.kind == EntryKind.collection
                                ? AppColors.forest
                                : AppColors.navy,
                          ),
                        ),
                      ),
                  ]),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: () => onGo(NavItem.accounting),
                child: const Text('Open cash book')),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 2),
        child: Text(text,
            style: const TextStyle(
                color: AppColors.navy,
                fontWeight: FontWeight.w800,
                fontSize: 15)),
      );
}
