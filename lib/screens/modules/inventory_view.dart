import 'package:flutter/material.dart';
import '../../widgets/portal_widgets.dart';

class InventoryView extends StatefulWidget {
  const InventoryView({super.key});

  @override
  State<InventoryView> createState() => _InventoryViewState();
}

class _InventoryViewState extends State<InventoryView> {
  final items = <String>['Sample office supplies'];
  bool adding = false;

  @override
  Widget build(BuildContext context) => adding
      ? _inventoryForm()
      : ModuleScaffold(
          title: 'Inventory & Equipment',
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Inventory records',
                      style: TextStyle(
                        color: navy,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  PrimaryPillButton(
                    label: '+ Add Item',
                    onPressed: () => setState(() => adding = true),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const TableHeader(
                  ['NO.', 'ITEM NAME', 'CATEGORY', 'QUANTITY', 'ACTION']),
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) => DataRowTile(
                    cells: ['${i + 1}', items[i], 'General', '1', 'Update'],
                  ),
                ),
              ),
            ],
          ),
        );

  Widget _inventoryForm() => ModuleScaffold(
        title: 'Add to Inventory',
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () => setState(() => adding = false),
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Back to List'),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: InventoryForm(
                onSave: (name) => setState(() {
                  items.add(name);
                  adding = false;
                }),
              ),
            ),
          ],
        ),
      );
}

class InventoryForm extends StatefulWidget {
  final ValueChanged<String> onSave;

  const InventoryForm({super.key, required this.onSave});

  @override
  State<InventoryForm> createState() => _InventoryFormState();
}

class _InventoryFormState extends State<InventoryForm> {
  final name = TextEditingController();
  final desc = TextEditingController();
  final qty = TextEditingController();
  String category = 'Select a Category';

  @override
  Widget build(BuildContext context) => ListView(
        children: [
          const Text(
            'ITEM INFORMATION',
            style: TextStyle(
              color: navy,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: name,
            decoration: const InputDecoration(
              labelText: 'Item Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(
              labelText: 'Category',
              border: OutlineInputBorder(),
            ),
            items: [
              'Select a Category',
              'Office Supplies',
              'Equipment',
              'Furniture',
              'Cleaning Supplies',
              'Other',
            ]
                .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                .toList(),
            onChanged: (v) => setState(() => category = v!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: qty,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Quantity',
              border: OutlineInputBorder(),
            ),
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
              label: 'Save Item',
              onPressed: () {
                if (name.text.trim().isNotEmpty) {
                  widget.onSave(name.text.trim());
                }
              },
            ),
          ),
        ],
      );
}