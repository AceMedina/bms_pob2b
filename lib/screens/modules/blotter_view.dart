import 'package:flutter/material.dart';
import '../../widgets/portal_widgets.dart';

class BlotterView extends StatefulWidget {
  const BlotterView({super.key});

  @override
  State<BlotterView> createState() => _BlotterViewState();
}

class _BlotterViewState extends State<BlotterView> {
  final cases = <String>['Sample community incident'];

  @override
  Widget build(BuildContext context) => ModuleScaffold(
        title: 'Blotter & Cases',
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                PrimaryPillButton(
                  label: '+ Add Case',
                  onPressed: _add,
                ),
              ],
            ),
            const SizedBox(height: 8),
            const TableHeader(['NO.', 'CASE / INCIDENT', 'STATUS', 'ACTION']),
            Expanded(
              child: ListView.builder(
                itemCount: cases.length,
                itemBuilder: (_, i) => DataRowTile(
                  cells: ['${i + 1}', cases[i], 'For review', 'View'],
                ),
              ),
            ),
          ],
        ),
      );

  void _add() {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Blotter Case'),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(labelText: 'Incident title'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (c.text.trim().isNotEmpty) {
                setState(() => cases.add(c.text.trim()));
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