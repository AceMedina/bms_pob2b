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
  String category = 'Category';

  @override
  Widget build(BuildContext context) => ModuleScaffold(
        title: 'Residents List',
        child: Column(
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 240,
                  height: 40,
                  child: TextField(
                    controller: search,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search, size: 18),
                      hintText: 'Search',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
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
                SizedBox(
                  height: 40,
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                      search.clear();
                      category = 'Category';
                    }),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: navy,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.filter_alt_outlined, size: 17),
                    label: const Text('Filter', style: TextStyle(fontSize: 12.5)),
                  ),
                ),
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: line),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: category,
                      style: const TextStyle(fontSize: 12.5, color: navy),
                      icon: const Icon(Icons.keyboard_arrow_down, size: 18),
                      items: const [
                        DropdownMenuItem(
                            value: 'Category', child: Text('Category')),
                        DropdownMenuItem(
                            value: 'Registered Voter',
                            child: Text('Registered Voter')),
                        DropdownMenuItem(
                            value: 'Senior Citizen',
                            child: Text('Senior Citizen')),
                        DropdownMenuItem(value: 'PWD', child: Text('PWD')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => category = v);
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                PrimaryPillButton(
                  label: '+ Add Resident',
                  onPressed: () => _addDialog(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const TableHeader(['NO.', 'NAME', 'ACTION']),
            Expanded(
              child: ListView.builder(
                itemCount: names
                    .where((n) =>
                        n.toLowerCase().contains(search.text.toLowerCase()))
                    .length,
                itemBuilder: (context, i) {
                  final name = names
                      .where((n) =>
                          n.toLowerCase().contains(search.text.toLowerCase()))
                      .toList()[i];
                  return DataRowTile(
                    cells: ['${i + 1}', name, 'Update Record   |   Archive Record'],
                    onTap: () => _addDialog(context, initial: name),
                  );
                },
              ),
            ),
          ],
        ),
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