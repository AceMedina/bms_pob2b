import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/portal_widgets.dart';

class InventoryView extends StatefulWidget {
  const InventoryView({super.key});

  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  final _db = Supabase.instance.client;
  final _searchCtrl = TextEditingController();

  List<dynamic> _items = [];
  bool _loading = true;
  bool adding = false;
  dynamic _editingItem;
  String _categoryFilter = 'All';

  static const _categories = [
    'Office Supplies',
    'Equipment & Tents',
    'Furniture & Chairs',
    'Medical & Rescue Gear',
    'Barangay Vehicle',
    'Cleaning Supplies',
    'Other',
  ];

  static const _conditions = ['Good', 'For Repair', 'Damaged'];

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    setState(() => _loading = true);
    try {
      final rows = await _db
          .from('inventory_items')
          .select()
          .eq('is_archived', false)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        _items = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast('Failed to load inventory: $e', isError: true);
    }
  }

  void _toast(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red.shade700 : navy,
      ),
    );
  }

  Future<void> _archiveItem(dynamic item) async {
    try {
      await _db
          .from('inventory_items')
          .update({'is_archived': true})
          .eq('id', item['id']);
      _toast('Item moved to archive.');
      _loadItems();
    } catch (e) {
      _toast('Could not archive item: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (adding || _editingItem != null) {
      return _inventoryForm(existing: _editingItem);
    }

    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = _items.where((item) {
      final cat = (item['category'] ?? '').toString();
      if (_categoryFilter != 'All' && cat != _categoryFilter) return false;
      if (q.isEmpty) return true;
      final code = (item['item_code'] ?? '').toString().toLowerCase();
      final name = (item['name'] ?? '').toString().toLowerCase();
      final loc = (item['location_or_holder'] ?? '').toString().toLowerCase();
      return code.contains(q) || name.contains(q) || loc.contains(q);
    }).toList();

    return ModuleScaffold(
      title: 'Inventory & Equipment',
      child: Column(
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Inventory records',
                style: TextStyle(
                  color: navy,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 210,
                    height: 38,
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(fontSize: 12.5),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search, size: 17),
                        hintText: 'Search ID, item, holder...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: line),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: line),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _categoryFilter,
                        style: const TextStyle(fontSize: 12, color: navy),
                        items: ['All', ..._categories]
                            .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _categoryFilter = v);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  PrimaryPillButton(
                    label: '+ Add Item',
                    onPressed: () => setState(() {
                      adding = true;
                      _editingItem = null;
                    }),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: const BoxDecoration(
              color: Color(0xFFE5E7EB),
              border: Border(bottom: BorderSide(color: line)),
            ),
            child: const Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'ITEM ID',
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4B5563),
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    'ITEM NAME',
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4B5563),
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'CATEGORY',
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4B5563),
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'QTY / AVAIL.',
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4B5563),
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'CONDITION',
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4B5563),
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'ACTION',
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF4B5563),
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                ? const Center(
                    child: Text(
                      'No inventory items found.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadItems,
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final item = filtered[i];
                        final code = (item['item_code'] ?? '—').toString();
                        final name = (item['name'] ?? '').toString();
                        final cat = (item['category'] ?? 'General').toString();
                        final qty = item['quantity'] ?? 0;
                        final avail = item['available_quantity'] ?? qty;
                        final cond = (item['condition'] ?? 'Good').toString();

                        return Container(
                          height: 54,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: i.isEven
                                ? Colors.white
                                : const Color(0xFFF9F9F9),
                            border: const Border(
                              bottom: BorderSide(color: line),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Text(
                                    code,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: navy,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 4,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Text(
                                    name,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Text(
                                    cat,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  '$avail / $qty',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  cond,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: cond == 'Good'
                                        ? green
                                        : (cond == 'For Repair'
                                              ? Colors.orange.shade800
                                              : Colors.red.shade700),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Center(
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        TextButton(
                                          onPressed: () => setState(() {
                                            _editingItem = item;
                                            adding = false;
                                          }),
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            minimumSize: Size.zero,
                                          ),
                                          child: const Text(
                                            'Update',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                        ),
                                        const Text(
                                          '|',
                                          style: TextStyle(
                                            color: Colors.black26,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () => _archiveItem(item),
                                          style: TextButton.styleFrom(
                                            foregroundColor:
                                                Colors.red.shade700,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            minimumSize: Size.zero,
                                          ),
                                          child: const Text(
                                            'Archive',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _inventoryForm({dynamic existing}) {
    final isEdit = existing != null;
    return ModuleScaffold(
      title: isEdit ? 'Update Inventory Item' : 'Add to Inventory',
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () => setState(() {
                adding = false;
                _editingItem = null;
              }),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Back to List'),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: InventoryForm(
              existing: existing,
              categories: _categories,
              conditions: _conditions,
              onSaved: () {
                setState(() {
                  adding = false;
                  _editingItem = null;
                });
                _toast(
                  isEdit ? 'Inventory updated.' : 'Item added to inventory!',
                );
                _loadItems();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class InventoryForm extends StatefulWidget {
  final dynamic existing;
  final List<String> categories;
  final List<String> conditions;
  final VoidCallback onSaved;

  const InventoryForm({
    super.key,
    this.existing,
    required this.categories,
    required this.conditions,
    required this.onSaved,
  });

  @override
  State<InventoryForm> createState() => _InventoryFormState();
}

class _InventoryFormState extends State<InventoryForm> {
  final _db = Supabase.instance.client;
  late final TextEditingController name;
  late final TextEditingController desc;
  late final TextEditingController qty;
  late final TextEditingController availQty;
  late final TextEditingController location;

  late String category;
  late String condition;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    name = TextEditingController(
      text: e != null ? (e['name'] ?? '').toString() : '',
    );
    desc = TextEditingController(
      text: e != null ? (e['description'] ?? '').toString() : '',
    );
    qty = TextEditingController(
      text: e != null ? '${e['quantity'] ?? 1}' : '1',
    );
    availQty = TextEditingController(
      text: e != null
          ? '${e['available_quantity'] ?? e['quantity'] ?? 1}'
          : '1',
    );
    location = TextEditingController(
      text: e != null
          ? (e['location_or_holder'] ?? 'Barangay Hall Storage').toString()
          : 'Barangay Hall Storage',
    );

    final existingCat = e != null ? (e['category'] ?? '').toString() : '';
    category = widget.categories.contains(existingCat)
        ? existingCat
        : widget.categories.first;

    final existingCond = e != null
        ? (e['condition'] ?? 'Good').toString()
        : 'Good';
    condition = widget.conditions.contains(existingCond)
        ? existingCond
        : widget.conditions.first;
  }

  @override
  void dispose() {
    name.dispose();
    desc.dispose();
    qty.dispose();
    availQty.dispose();
    location.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final existingCode = widget.existing != null
        ? (widget.existing['item_code'] ?? '').toString()
        : '';

    return ListView(
      children: [
        Row(
          children: [
            const Text(
              'ITEM INFORMATION',
              style: TextStyle(
                color: navy,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            if (existingCode.isNotEmpty) ...[
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: navy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  existingCode,
                  style: const TextStyle(
                    color: navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: name,
          decoration: const InputDecoration(
            labelText: 'Item Name *',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: widget.categories
                    .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => category = v);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: condition,
                decoration: const InputDecoration(
                  labelText: 'Condition',
                  border: OutlineInputBorder(),
                ),
                items: widget.conditions
                    .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => condition = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: qty,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Total Quantity',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: availQty,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Available Quantity',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: TextField(
                controller: location,
                decoration: const InputDecoration(
                  labelText: 'Storage Location / Assigned Holder',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: desc,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Item Description (optional)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerRight,
          child: PrimaryPillButton(
            label: saving ? 'Saving...' : 'Save Item',
            onPressed: () async {
              if (saving) return;
              if (name.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Please enter the item name.'),
                    backgroundColor: Colors.red.shade700,
                  ),
                );
                return;
              }
              setState(() => saving = true);

              final total = int.tryParse(qty.text.trim()) ?? 1;
              final avail = int.tryParse(availQty.text.trim()) ?? total;

              final payload = {
                'name': name.text.trim(),
                'category': category,
                'condition': condition,
                'quantity': total,
                'available_quantity': avail,
                'location_or_holder': location.text.trim(),
                'description': desc.text.trim(),
              };

              try {
                if (widget.existing != null) {
                  await _db
                      .from('inventory_items')
                      .update(payload)
                      .eq('id', widget.existing['id']);
                } else {
                  await _db.from('inventory_items').insert(payload);
                }
                if (!context.mounted) return;
                widget.onSaved();
              } catch (e) {
                setState(() => saving = false);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to save item: $e'),
                    backgroundColor: Colors.red.shade700,
                  ),
                );
              }
            },
          ),
        ),
      ],
    );
  }
}
