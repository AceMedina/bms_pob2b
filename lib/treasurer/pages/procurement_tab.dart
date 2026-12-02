import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

const _flex = [1, 5, 2, 2, 2, 2, 2];

/// Annual Procurement Plan (Annex 4): planned amount per item, spread over
/// the four quarters.
class ProcurementTab extends StatelessWidget {
  const ProcurementTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = store.appItems;
        double q(double Function(AppItem) f) =>
            r2(items.fold(0.0, (s, i) => s + f(i)));
        final total = q((i) => i.total);

        return Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: () => showAppItemDialog(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add item'),
                  ),
                  Text('FY ${TreasurerStore.fiscalYear} · ${items.length} items',
                      style: const TextStyle(color: AppColors.muted)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: items.isEmpty
                  ? const EmptyState('No procurement items yet')
                  : LayoutBuilder(
                      builder: (context, c) => c.maxWidth >= 760
                          ? _table(context, items, total, q)
                          : _cards(context, items, total),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _table(BuildContext context, List<AppItem> items, double total,
      double Function(double Function(AppItem)) q) {
    Widget row(List<Widget> cells,
        {Color bg = Colors.white, VoidCallback? onTap, Widget? trailing}) {
      return InkWell(
        onTap: onTap,
        child: Container(
          color: bg,
          padding: const EdgeInsets.fromLTRB(14, 10, 0, 10),
          child: Row(children: [
            for (var i = 0; i < cells.length; i++)
              Expanded(
                  flex: _flex[i],
                  child: Padding(
                      padding: const EdgeInsets.only(right: 8), child: cells[i])),
            SizedBox(width: 40, child: trailing),
          ]),
        ),
      );
    }

    Text head(String s, {bool right = false}) => Text(s,
        textAlign: right ? TextAlign.right : TextAlign.left,
        style: const TextStyle(
            color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w600));

    final children = <Widget>[
      row([
        head('NO.'),
        head('DESCRIPTION'),
        head('TOTAL', right: true),
        head('1ST QTR', right: true),
        head('2ND QTR', right: true),
        head('3RD QTR', right: true),
        head('4TH QTR', right: true),
      ], bg: const Color(0xFFFAFAFA)),
    ];

    for (final g in AppGroup.order) {
      final inGroup = items.where((i) => i.group == g).toList();
      if (inGroup.isEmpty) continue;
      children.add(Container(
        width: double.infinity,
        color: AppColors.navyBg,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(g.toUpperCase(),
            style: const TextStyle(
                color: AppColors.navy,
                fontWeight: FontWeight.w800,
                fontSize: 12)),
      ));
      for (final i in inGroup) {
        children.add(row(
          [
            Text(i.itemNo),
            Text(i.description),
            Amount(i.total, dash: true, bold: true),
            Amount(i.q1, dash: true),
            Amount(i.q2, dash: true),
            Amount(i.q3, dash: true),
            Amount(i.q4, dash: true),
          ],
          onTap: () => showAppItemDialog(context, existing: i),
          trailing: _menu(context, i),
        ));
        children.add(const Divider(height: 1, color: AppColors.border));
      }
    }
    children.add(row([
      const SizedBox(),
      const Text('TOTAL', style: TextStyle(fontWeight: FontWeight.w800)),
      Amount(total, bold: true),
      Amount(q((i) => i.q1), bold: true),
      Amount(q((i) => i.q2), bold: true),
      Amount(q((i) => i.q3), bold: true),
      Amount(q((i) => i.q4), bold: true),
    ], bg: const Color(0xFFFAFAFA)));

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(child: Column(children: children)),
    );
  }

  Widget _cards(BuildContext context, List<AppItem> items, double total) {
    return ListView(
      children: [
        for (final g in AppGroup.order)
          if (items.any((i) => i.group == g)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 6, 2, 8),
              child: Text(g.toUpperCase(),
                  style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 12)),
            ),
            for (final i in items.where((i) => i.group == g)) ...[
              InkWell(
                onTap: () => showAppItemDialog(context, existing: i),
                child: WhiteCard(
                  padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                i.itemNo.isEmpty
                                    ? i.description
                                    : '${i.itemNo}. ${i.description}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13)),
                            const SizedBox(height: 4),
                            Text(
                              'Q1 ${moneyOrDash(i.q1)}  ·  Q2 ${moneyOrDash(i.q2)}  ·  '
                              'Q3 ${moneyOrDash(i.q3)}  ·  Q4 ${moneyOrDash(i.q4)}',
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      Text(moneyOrDash(i.total),
                          style: const TextStyle(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w700)),
                      _menu(context, i),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        WhiteCard(
          child: Row(children: [
            const Expanded(
                child: Text('TOTAL',
                    style: TextStyle(fontWeight: FontWeight.w800))),
            Text(peso(total),
                style: const TextStyle(
                    color: AppColors.navy, fontWeight: FontWeight.w800)),
          ]),
        ),
      ],
    );
  }

  Widget _menu(BuildContext context, AppItem i) => PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, size: 18),
        padding: EdgeInsets.zero,
        onSelected: (v) async {
          if (v == 'edit') {
            showAppItemDialog(context, existing: i);
          } else {
            final ok = await confirmDialog(context,
                title: 'Delete item?',
                message: '"${i.description}" will be removed from the plan.',
                confirmLabel: 'Delete');
            if (!ok || !context.mounted) return;
            final err = await store.deleteAppItem(i.id);
            if (err != null && context.mounted) showSnack(context, err);
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'edit', child: Text('Edit')),
          PopupMenuItem(value: 'delete', child: Text('Delete')),
        ],
      );
}

Future<void> showAppItemDialog(BuildContext context, {AppItem? existing}) =>
    showDialog<bool>(
        context: context, builder: (_) => _AppItemDialog(existing: existing));

class _AppItemDialog extends StatefulWidget {
  const _AppItemDialog({this.existing});
  final AppItem? existing;

  @override
  State<_AppItemDialog> createState() => _AppItemDialogState();
}

class _AppItemDialogState extends State<_AppItemDialog> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _no, _desc, _q1, _q2, _q3, _q4;
  late String _group;

  String _fmt(double v) => v == 0 ? '' : v.toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    var next = 1;
    for (final i in store.appItems) {
      final n = int.tryParse(i.itemNo);
      if (n != null && n >= next) next = n + 1;
    }
    _no = TextEditingController(text: e?.itemNo ?? '$next');
    _desc = TextEditingController(text: e?.description ?? '');
    _q1 = TextEditingController(text: _fmt(e?.q1 ?? 0));
    _q2 = TextEditingController(text: _fmt(e?.q2 ?? 0));
    _q3 = TextEditingController(text: _fmt(e?.q3 ?? 0));
    _q4 = TextEditingController(text: _fmt(e?.q4 ?? 0));
    _group = e?.group ?? AppGroup.supplies;
  }

  @override
  void dispose() {
    for (final c in [_no, _desc, _q1, _q2, _q3, _q4]) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(TextEditingController c) => r2(parseMoney(c.text) ?? 0);

  Future<String?> _submit() {
    final base = widget.existing ??
        const AppItem(id: '', itemNo: '', description: '', group: '');
    return store.saveAppItem(base.copyWith(
      itemNo: _no.text.trim(),
      description: _desc.text.trim(),
      group: _group,
      q1: _v(_q1),
      q2: _v(_q2),
      q3: _v(_q3),
      q4: _v(_q4),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return FormDialog(
      title: widget.existing == null ? 'Add procurement item' : 'Edit procurement item',
      formKey: _key,
      onSubmit: _submit,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 90,
                child: TextFormField(
                    controller: _no,
                    decoration: const InputDecoration(labelText: 'Item no.')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _desc,
                  decoration: const InputDecoration(labelText: 'Description'),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Enter a description' : null,
                ),
              ),
            ],
          ),
          formGap,
          DropdownButtonFormField<String>(
            value: _group,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              for (final g in AppGroup.order)
                DropdownMenuItem(
                    value: g, child: Text(g, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (v) => setState(() => _group = v ?? _group),
          ),
          formGap,
          Row(children: [
            Expanded(
                child: MoneyField(
                    controller: _q1, label: '1st quarter', required: false)),
            const SizedBox(width: 12),
            Expanded(
                child: MoneyField(
                    controller: _q2, label: '2nd quarter', required: false)),
          ]),
          formGap,
          Row(children: [
            Expanded(
                child: MoneyField(
                    controller: _q3, label: '3rd quarter', required: false)),
            const SizedBox(width: 12),
            Expanded(
                child: MoneyField(
                    controller: _q4, label: '4th quarter', required: false)),
          ]),
        ],
      ),
    );
  }
}
