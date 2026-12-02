import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

const _all = 'All Categories';

/// Property inventory. Adding, editing and archiving happens here; residents
/// only see non-archived items and never see cost, supplier or funding.
class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Inventory',
      child: StoreGate(builder: (context) => const _InventoryBody()),
    );
  }
}

class _InventoryBody extends StatefulWidget {
  const _InventoryBody();

  @override
  State<_InventoryBody> createState() => _InventoryBodyState();
}

class _InventoryBodyState extends State<_InventoryBody> {
  String query = '';
  String category = _all;
  bool showArchived = false;

  static const _labels = [
    'ID', 'ITEM', 'CATEGORY', 'QTY', 'UNIT COST', 'TOTAL', 'CONDITION'
  ];
  static const _flex = [2, 4, 3, 2, 2, 3, 2];

  @override
  Widget build(BuildContext context) {
    final active = store.activeInventory;
    final categories = [
      _all,
      ...({for (final i in store.inventory) i.category}.toList()..sort()),
    ];
    final current = categories.contains(category) ? category : _all;
    final q = query.trim().toLowerCase();
    final list = store.inventory.where((i) {
      if (i.archived && !showArchived) return false;
      if (current != _all && i.category != current) return false;
      return q.isEmpty ||
          i.name.toLowerCase().contains(q) ||
          i.id.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => a.id.compareTo(b.id));

    final value = r2(active.fold(0.0, (s, i) => s + i.totalCost));
    final archivedCount = store.inventory.length - active.length;

    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SearchField(
                hint: 'Search items',
                onChanged: (v) => setState(() => query = v),
              ),
              CategoryDropdown(
                value: current,
                items: categories,
                onChanged: (v) => setState(() => category = v),
              ),
              FilterChip(
                label: Text('Show archived ($archivedCount)'),
                selected: showArchived,
                onSelected: (v) => setState(() => showArchived = v),
              ),
              FilledButton.icon(
                onPressed: () => showInventoryDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add inventory'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        StatGrid(maxCols: 3, items: [
          StatItem('Items on record', '${active.length}'),
          StatItem('Total value', peso(value)),
          StatItem('Needs attention', '${store.inventoryNeedingAttention}',
              sub: 'Poor or unserviceable',
              color: store.inventoryNeedingAttention > 0
                  ? AppColors.warn
                  : AppColors.navy),
        ]),
        const SizedBox(height: 14),
        Expanded(
          child: list.isEmpty
              ? const EmptyState('No items found')
              : LayoutBuilder(
                  builder: (context, c) =>
                      c.maxWidth >= 760 ? _table(list) : _cards(list),
                ),
        ),
      ],
    );
  }

  Widget _menu(BuildContext context, InventoryItem it) =>
      PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, size: 18),
        padding: EdgeInsets.zero,
        onSelected: (v) async {
          if (v == 'edit') {
            showInventoryDialog(context, existing: it);
            return;
          }
          if (!it.archived) {
            final ok = await confirmDialog(context,
                title: 'Archive item?',
                message:
                    '"${it.name}" will be hidden from residents and left out of the inventory report. You can restore it later.',
                confirmLabel: 'Archive');
            if (!ok || !context.mounted) return;
          }
          final err = await store.saveInventory(it.copyWith(archived: !it.archived));
          if (err != null && context.mounted) showSnack(context, err);
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'edit', child: Text('Edit')),
          PopupMenuItem(
              value: 'archive',
              child: Text(it.archived ? 'Restore' : 'Archive')),
        ],
      );

  Widget _condition(InventoryItem i) {
    if (i.archived) return const Pill('Archived', fg: AppColors.muted, bg: Color(0xFFEDEDED));
    if (i.condition == 'Poor' || i.condition == 'Unserviceable') {
      return Pill.warn(i.condition);
    }
    return Text(i.condition);
  }

  Widget _table(List<InventoryItem> list) {
    Widget line(Color bg, List<Widget> cells, double height,
        {VoidCallback? onTap, Widget? trailing}) {
      return InkWell(
        onTap: onTap,
        child: Container(
          height: height,
          color: bg,
          padding: const EdgeInsets.only(left: 16),
          child: Row(
            children: [
              for (var i = 0; i < cells.length; i++)
                Expanded(
                  flex: _flex[i],
                  child: Align(
                    alignment: (i == 3 || i == 4 || i == 5)
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: cells[i],
                    ),
                  ),
                ),
              SizedBox(width: 44, child: trailing),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          line(
            const Color(0xFFFAFAFA),
            [
              for (final l in _labels)
                Text(l,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    )),
            ],
            40,
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (context, i) {
                final it = list[i];
                final muted = it.archived ? AppColors.muted : null;
                return line(
                  i.isEven ? Colors.white : const Color(0xFFF9F9F9),
                  [
                    Text(it.id, style: TextStyle(color: muted)),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontWeight: FontWeight.w600, color: muted)),
                        if (it.location.isNotEmpty)
                          Text(it.location,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 11)),
                      ],
                    ),
                    Text(it.category,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: muted)),
                    Text('${it.quantity} ${it.unit}'.trim()),
                    Text(moneyOrDash(it.unitCost)),
                    Text(moneyOrDash(it.totalCost),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    _condition(it),
                  ],
                  56,
                  onTap: () => showInventoryDialog(context, existing: it),
                  trailing: _menu(context, it),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _cards(List<InventoryItem> list) {
    return ListView.separated(
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final it = list[i];
        return InkWell(
          onTap: () => showInventoryDialog(context, existing: it),
          child: WhiteCard(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Flexible(
                          child: Text(it.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                        ),
                        const SizedBox(width: 8),
                        if (it.archived)
                          const Pill('Archived',
                              fg: AppColors.muted, bg: Color(0xFFEDEDED)),
                      ]),
                      const SizedBox(height: 4),
                      Text(
                        [it.id, it.category, it.location, it.condition]
                            .where((s) => s.isNotEmpty)
                            .join(' · '),
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${it.quantity} ${it.unit}'.trim() +
                            (it.unitCost > 0
                                ? '  ·  ${peso(it.unitCost)} each  ·  ${peso(it.totalCost)}'
                                : ''),
                        style: const TextStyle(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                _menu(context, it),
              ],
            ),
          ),
        );
      },
    );
  }
}

Future<void> showInventoryDialog(BuildContext context,
        {InventoryItem? existing}) =>
    showDialog<bool>(
        context: context, builder: (_) => _InventoryDialog(existing: existing));

class _InventoryDialog extends StatefulWidget {
  const _InventoryDialog({this.existing});
  final InventoryItem? existing;

  @override
  State<_InventoryDialog> createState() => _InventoryDialogState();
}

class _InventoryDialogState extends State<_InventoryDialog> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _name, _qty, _unit, _location;
  late final TextEditingController _cost, _supplier, _remarks;
  late String _category, _condition, _funding;
  DateTime? _acquired;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _qty = TextEditingController(text: e == null ? '' : '${e.quantity}');
    _unit = TextEditingController(text: e?.unit ?? '');
    _location = TextEditingController(text: e?.location ?? '');
    _cost = TextEditingController(
        text: e == null || e.unitCost == 0 ? '' : e.unitCost.toStringAsFixed(2));
    _supplier = TextEditingController(text: e?.supplier ?? '');
    _remarks = TextEditingController(text: e?.remarks ?? '');
    _category = e?.category ?? InventoryLists.categories.first;
    _condition = e?.condition ?? 'New';
    _funding = e?.fundingSource ?? InventoryLists.funding.first;
    _acquired = e?.dateAcquired;
  }

  @override
  void dispose() {
    for (final c in [_name, _qty, _unit, _location, _cost, _supplier, _remarks]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<String?> _submit() {
    final base = widget.existing ??
        const InventoryItem(id: '', name: '', category: '', quantity: 0);
    return store.saveInventory(base.copyWith(
      name: _name.text.trim(),
      category: _category,
      quantity: int.parse(_qty.text.trim()),
      unit: _unit.text.trim(),
      location: _location.text.trim(),
      condition: _condition,
      unitCost: r2(parseMoney(_cost.text) ?? 0),
      supplier: _supplier.text.trim(),
      fundingSource: _funding,
      dateAcquired: _acquired,
      clearDate: _acquired == null,
      remarks: _remarks.text.trim(),
    ));
  }

  Widget _dropdown(String label, String value, List<String> items,
      ValueChanged<String> onChanged) {
    final list = items.contains(value) ? items : [value, ...items];
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final i in list)
          DropdownMenuItem(value: i, child: Text(i, overflow: TextOverflow.ellipsis)),
      ],
      onChanged: (v) => setState(() => onChanged(v ?? value)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return FormDialog(
      title: editing ? 'Edit inventory item' : 'Add inventory item',
      formKey: _key,
      onSubmit: _submit,
      child: Column(
        children: [
          if (editing)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text('ID ${widget.existing!.id}',
                    style: const TextStyle(color: AppColors.muted)),
              ),
            ),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Item name'),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Enter the item name' : null,
          ),
          formGap,
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: _dropdown('Category', _category, InventoryLists.categories,
                  (v) => _category = v),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _dropdown('Condition', _condition, InventoryLists.conditions,
                  (v) => _condition = v),
            ),
          ]),
          formGap,
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: TextFormField(
                controller: _qty,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity'),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  return n == null || n < 0 ? 'Whole number, 0 or more' : null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _unit,
                decoration: const InputDecoration(
                    labelText: 'Unit', hintText: 'pcs, set, box'),
              ),
            ),
          ]),
          formGap,
          TextFormField(
            controller: _location,
            decoration: const InputDecoration(labelText: 'Location'),
          ),
          formGap,
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: MoneyField(
                  controller: _cost,
                  label: 'Unit cost',
                  required: false,
                  allowZero: true),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DateField(
                label: 'Date acquired',
                value: _acquired,
                clearable: true,
                first: DateTime(1990),
                last: DateTime(2100),
                onChanged: (d) => setState(() => _acquired = d),
              ),
            ),
          ]),
          formGap,
          _dropdown('Funding source', _funding, InventoryLists.funding,
              (v) => _funding = v),
          formGap,
          TextFormField(
            controller: _supplier,
            decoration: const InputDecoration(labelText: 'Supplier (optional)'),
          ),
          formGap,
          TextFormField(
            controller: _remarks,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Remarks (optional)'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Cost, supplier and funding are for the treasurer only. Residents see the name, quantity, location and condition.',
            style: TextStyle(color: AppColors.muted, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}
