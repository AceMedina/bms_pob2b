import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// Collections and disbursements for one month, laid out like the posted
/// "Itemized Monthly Collection and Disbursement" form.
class CashBookTab extends StatefulWidget {
  const CashBookTab({super.key});

  @override
  State<CashBookTab> createState() => _CashBookTabState();
}

class _CashBookTabState extends State<CashBookTab> {
  late int month = store.defaultMonth;

  static final _months = [
    for (final m in monthNames) '$m ${TreasurerStore.fiscalYear}'
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final collections = store.entriesFor(EntryKind.collection, month);
        final disbursements = store.entriesFor(EntryKind.disbursement, month);
        final tc = store.total(EntryKind.collection, month: month);
        final td = store.total(EntryKind.disbursement, month: month);

        return Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CategoryDropdown(
                    value: _months[month - 1],
                    items: _months,
                    onChanged: (v) => setState(() => month = _months.indexOf(v) + 1),
                  ),
                  FilledButton.icon(
                    onPressed: () => showEntryDialog(context, EntryKind.collection),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add collection'),
                  ),
                  FilledButton.icon(
                    onPressed: () =>
                        showEntryDialog(context, EntryKind.disbursement),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add disbursement'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    StatGrid(maxCols: 3, items: [
                      StatItem('Total collection', peso(tc),
                          color: AppColors.forest),
                      StatItem('Total expenses', peso(td)),
                      StatItem('Net for the month', peso(r2(tc - td)),
                          color: tc - td < 0 ? AppColors.danger : AppColors.navy),
                    ]),
                    const SizedBox(height: 14),
                    LayoutBuilder(builder: (context, c) {
                      final left = _EntryPanel(
                          kind: EntryKind.collection,
                          entries: collections,
                          total: tc);
                      final right = _EntryPanel(
                          kind: EntryKind.disbursement,
                          entries: disbursements,
                          total: td);
                      if (c.maxWidth >= 860) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: left),
                            const SizedBox(width: 14),
                            Expanded(child: right),
                          ],
                        );
                      }
                      return Column(children: [
                        left,
                        const SizedBox(height: 14),
                        right,
                      ]);
                    }),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EntryPanel extends StatelessWidget {
  const _EntryPanel(
      {required this.kind, required this.entries, required this.total});
  final EntryKind kind;
  final List<LedgerEntry> entries;
  final double total;

  @override
  Widget build(BuildContext context) {
    final isIn = kind == EntryKind.collection;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.navyBg,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(isIn ? 'COLLECTION' : 'DISBURSEMENT',
                      style: const TextStyle(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5)),
                ),
                Text(peso(total),
                    style: const TextStyle(
                        color: AppColors.navy, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                  isIn ? 'No collections this month' : 'No disbursements this month',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted)),
            )
          else
            for (var i = 0; i < entries.length; i++)
              _EntryRow(entry: entries[i], shaded: i.isOdd),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, required this.shaded});
  final LedgerEntry entry;
  final bool shaded;

  @override
  Widget build(BuildContext context) {
    final line = store.line(entry.lineId);
    final sub = [
      if (entry.reference.isNotEmpty) entry.reference,
      if (line != null) line.label,
    ].join(' · ');

    return InkWell(
      onTap: () => showEntryDialog(context, entry.kind, existing: entry),
      child: Container(
        color: shaded ? const Color(0xFFF9F9F9) : Colors.white,
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 52,
              child: Text(
                '${monthNames[entry.date.month - 1].substring(0, 3)} ${entry.date.day}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.particulars,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 3),
                  if (entry.unclassified)
                    const Pill.warn('Needs account', icon: Icons.error_outline)
                  else if (sub.isNotEmpty)
                    Text(sub,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(money(entry.amount),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 18),
              padding: EdgeInsets.zero,
              onSelected: (v) async {
                if (v == 'edit') {
                  showEntryDialog(context, entry.kind, existing: entry);
                } else {
                  final ok = await confirmDialog(context,
                      title: 'Delete entry?',
                      message:
                          '${entry.particulars} (${peso(entry.amount)}) will be removed from the cash book.',
                      confirmLabel: 'Delete');
                  if (!ok || !context.mounted) return;
                  final err = await store.deleteEntry(entry.id);
                  if (err != null && context.mounted) showSnack(context, err);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showEntryDialog(BuildContext context, EntryKind kind,
    {LedgerEntry? existing}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => _EntryDialog(kind: kind, existing: existing),
  );
}

class _EntryDialog extends StatefulWidget {
  const _EntryDialog({required this.kind, this.existing});
  final EntryKind kind;
  final LedgerEntry? existing;

  @override
  State<_EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<_EntryDialog> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _who;
  late final TextEditingController _amount;
  late final TextEditingController _ref;
  late DateTime _date;
  late String _lineId;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _who = TextEditingController(text: e?.particulars ?? '');
    _amount = TextEditingController(text: e == null ? '' : e.amount.toStringAsFixed(2));
    _ref = TextEditingController(text: e?.reference ?? '');
    _date = e?.date ?? store.defaultEntryDate;
    _lineId = e?.lineId ?? '';
  }

  @override
  void dispose() {
    _who.dispose();
    _amount.dispose();
    _ref.dispose();
    super.dispose();
  }

  Future<String?> _submit() {
    final base = widget.existing ??
        LedgerEntry(
            id: '',
            kind: widget.kind,
            date: _date,
            particulars: '',
            amount: 0);
    return store.saveEntry(base.copyWith(
      date: _date,
      particulars: _who.text.trim(),
      amount: r2(parseMoney(_amount.text) ?? 0),
      lineId: _lineId,
      reference: _ref.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isIn = widget.kind == EntryKind.collection;
    final lines = store.budgetLines
        .where((l) => isIn ? l.isIncome : !l.isIncome)
        .toList();
    final value = lines.any((l) => l.id == _lineId) ? _lineId : '';
    final fy = TreasurerStore.fiscalYear;

    return FormDialog(
      title: '${widget.existing == null ? 'Add' : 'Edit'} ${isIn ? 'collection' : 'disbursement'}',
      formKey: _key,
      onSubmit: _submit,
      child: Column(
        children: [
          TextFormField(
            controller: _who,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
                labelText: isIn ? 'Particulars / received from' : 'Particulars / payee'),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Enter the particulars' : null,
          ),
          formGap,
          MoneyField(controller: _amount, label: 'Amount'),
          formGap,
          DateField(
            label: 'Date',
            value: _date,
            first: DateTime(fy, 1, 1),
            last: DateTime(fy, 12, 31),
            onChanged: (d) => setState(() => _date = d ?? _date),
          ),
          formGap,
          DropdownButtonFormField<String>(
            value: value,
            isExpanded: true,
            menuMaxHeight: 360,
            decoration: const InputDecoration(labelText: 'Account'),
            items: [
              const DropdownMenuItem(value: '', child: Text('To classify later')),
              for (final l in lines)
                DropdownMenuItem(
                    value: l.id,
                    child: Text(l.label, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _lineId = v ?? ''),
          ),
          formGap,
          TextFormField(
            controller: _ref,
            decoration: InputDecoration(
                labelText: isIn
                    ? 'Official receipt no. (optional)'
                    : 'Voucher / check no. (optional)'),
          ),
        ],
      ),
    );
  }
}
