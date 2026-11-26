import 'package:flutter/material.dart';
import '../../widgets/portal_widgets.dart';

class ResidentsView extends StatefulWidget {
  const ResidentsView({super.key});

  @override
  State<ResidentsView> createState() => _ResidentsViewState();
}

class _ResidentsViewState extends State<ResidentsView> {
  final search = TextEditingController();
  final names = <String>['Alcedo, Carl'];

  @override
  Widget build(BuildContext context) => Column(
        children: [
          PageHeading(
            'Residents List',
            action: '+ Add Resident',
            onAction: () => _addDialog(context),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search resident',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => setState(() => search.clear()),
                icon: const Icon(Icons.filter_alt_outlined),
                label: const Text('Filter'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const TableHeader(['NO.', 'NAME', 'ACTION']),
          Expanded(
            child: ListView.builder(
              itemCount: names
                  .where(
                      (n) => n.toLowerCase().contains(search.text.toLowerCase()))
                  .length,
              itemBuilder: (context, i) {
                final name = names
                    .where((n) =>
                        n.toLowerCase().contains(search.text.toLowerCase()))
                    .toList()[i];
                return DataRowTile(
                  cells: ['${i + 1}', name, 'Update   |   Archive'],
                  onTap: () => _addDialog(context, initial: name),
                );
              },
            ),
          ),
        ],
      );

  // Add or update resident modal
  void _addDialog(BuildContext context, {String? initial}) {
    final c = TextEditingController(text: initial);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(initial == null ? 'Add Resident' : 'Update Resident'),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(labelText: 'Resident name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) {
                setState(() {
                  if (initial == null) {
                    names.add(c.text.trim());
                  } else {
                    final i = names.indexOf(initial);
                    if (i >= 0) names[i] = c.text.trim();
                  }
                });
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}