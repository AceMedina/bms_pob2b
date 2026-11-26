import 'package:flutter/material.dart';
import '../../widgets/portal_widgets.dart';

class ArchiveView extends StatefulWidget {
  const ArchiveView({super.key});

  @override
  State<ArchiveView> createState() => _ArchiveViewState();
}

class _ArchiveViewState extends State<ArchiveView> {
  String tab = 'Resident';

  @override
  Widget build(BuildContext context) => ModuleScaffold(
        title: 'Archive',
        child: Column(
          children: [
            Row(
              children: ['Resident', 'Inventory']
                  .map(
                    (v) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(v),
                        selected: tab == v,
                        selectedColor: navy,
                        labelStyle: TextStyle(
                          color: tab == v ? Colors.white : navy,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => tab = v),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            const TableHeader(['NO.', 'NAME', 'EMAIL / DETAILS', 'ACTION']),
            Expanded(
              child: ListView(
                children: [
                  DataRowTile(
                    cells: [
                      '1',
                      tab == 'Resident' ? 'Alcedo, Carl' : 'Sample item',
                      tab == 'Resident' ? '—' : 'Office supplies',
                      'Restore',
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}