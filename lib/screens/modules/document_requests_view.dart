import 'package:flutter/material.dart';
import '../../widgets/portal_widgets.dart';

class DocumentRequestsView extends StatefulWidget {
  const DocumentRequestsView({super.key});

  @override
  State<DocumentRequestsView> createState() => _DocumentRequestsViewState();
}

class _DocumentRequestsViewState extends State<DocumentRequestsView> {
  final requests = <String>[
    'Barangay Clearance — Pending',
    'Certificate of Residency — Approved',
  ];

  @override
  Widget build(BuildContext context) => ModuleScaffold(
        title: 'Document Request',
        child: Column(
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Request monitoring',
                style: TextStyle(
                  color: navy,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const TableHeader(['NO.', 'DOCUMENT / REQUEST', 'STATUS', 'ACTION']),
            Expanded(
              child: ListView.builder(
                itemCount: requests.length,
                itemBuilder: (_, i) => DataRowTile(
                  cells: [
                    '${i + 1}',
                    requests[i].split(' — ')[0],
                    requests[i].split(' — ')[1],
                    'View',
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}