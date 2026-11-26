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
  Widget build(BuildContext context) => Column(
        children: [
          const PageHeading('Archive'),
          Row(
            children: ['Resident', 'Inventory']
                .map(
                  (v) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(v),
                      selected: tab == v,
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
      );
}