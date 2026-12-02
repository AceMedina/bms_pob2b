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

  void _openItemDialog({dynamic existing}) {
    final isEdit = existing != null;
    final existingCode =
        isEdit ? (existing['item_code'] ?? '').toString() : '';

    final nameCtrl = TextEditingController(
      text: isEdit ? (existing['name'] ?? '').toString() : '',
    );
    final descCtrl = TextEditingController(
      text: isEdit ? (existing['description'] ?? '').toString() : '',
    );
    final qtyCtrl = TextEditingController(
      text: isEdit ? '${existing['quantity'] ?? 1}' : '1',
    );
    final availQtyCtrl = TextEditingController(
      text: isEdit
          ? '${existing['available_quantity'] ?? existing['quantity'] ?? 1}'
          : '1',
    );
    final locationCtrl = TextEditingController(
      text: isEdit
          ? (existing['location_or_holder'] ?? 'Barangay Hall Storage')
              .toString()
          : 'Barangay Hall Storage',
    );

    final existingCat = isEdit ? (existing['category'] ?? '').toString() : '';
    String category =
        _categories.contains(existingCat) ? existingCat : _categories.first;

    final existingCond =
        isEdit ? (existing['condition'] ?? 'Good').toString() : 'Good';
    String condition =
        _conditions.contains(existingCond) ? existingCond : _conditions.first;

    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => StandardFormDialog(
          title: isEdit
              ? (existingCode.isNotEmpty
                  ? 'Update Item · $existingCode'
                  : 'Update Inventory Item')
              : 'Add to Inventory',
          maxWidth: 520,
          saveLabel: 'Save Item',
          saving: saving,
          fields: [
            TextField(
              controller: nameCtrl,
              decoration: standardInputDecoration(labelText: 'Item Name *'),
            ),
            FormTwoCol(
              left: DropdownButtonFormField<String>(
                initialValue: category,
                isExpanded: true,
                decoration: standardDropdownDecoration('Category'),
                items: _categories
                    .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => category = v);
                },
              ),
              right: DropdownButtonFormField<String>(
                initialValue: condition,
                isExpanded: true,
                decoration: standardDropdownDecoration('Condition'),
                items: _conditions
                    .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => condition = v);
                },
              ),
            ),
            FormTwoCol(
              left: TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: standardInputDecoration(labelText: 'Total Quantity'),
              ),
              right: TextField(
                controller: availQtyCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    standardInputDecoration(labelText: 'Available Quantity'),
              ),
            ),
            TextField(
              controller: locationCtrl,
              decoration: standardInputDecoration(
                labelText: 'Storage Location / Assigned Holder',
              ),
            ),
            TextField(
              controller: descCtrl,
              maxLines: 3,
              decoration: standardInputDecoration(
                labelText: 'Item Description (optional)',
              ),
            ),
          ],
          onSave: () async {
            if (nameCtrl.text.trim().isEmpty) {
              _toast('Please enter the item name.', isError: true);
              return;
            }
            setDialogState(() => saving = true);

            final total = int.tryParse(qtyCtrl.text.trim()) ?? 1;
            final avail = int.tryParse(availQtyCtrl.text.trim()) ?? total;

            final payload = {
              'name': nameCtrl.text.trim(),
              'category': category,
              'condition': condition,
              'quantity': total,
              'available_quantity': avail,
              'location_or_holder': locationCtrl.text.trim(),
              'description': descCtrl.text.trim(),
            };

            try {
              if (isEdit) {
                await _db
                    .from('inventory_items')
                    .update(payload)
                    .eq('id', existing['id']);
              } else {
                await _db.from('inventory_items').insert(payload);
              }
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              _toast(
                isEdit ? 'Inventory updated.' : 'Item added to inventory!',
              );
              _loadItems();
            } catch (e) {
              setDialogState(() => saving = false);
              _toast('Failed to save item: $e', isError: true);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                    onPressed: () => _openItemDialog(),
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
                            final cat =
                                (item['category'] ?? 'General').toString();
                            final qty = item['quantity'] ?? 0;
                            final avail = item['available_quantity'] ?? qty;
                            final cond =
                                (item['condition'] ?? 'Good').toString();

                            return Container(
                              height: 54,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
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
                                              onPressed: () => _openItemDialog(
                                                existing: item,
                                              ),
                                              style: TextButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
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
                                              onPressed: () =>
                                                  _archiveItem(item),
                                              style: TextButton.styleFrom(
                                                foregroundColor:
                                                    Colors.red.shade700,
                                                padding:
                                                    const EdgeInsets.symmetric(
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
}