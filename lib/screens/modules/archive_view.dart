import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/portal_widgets.dart';

class ArchiveView extends StatefulWidget {
  const ArchiveView({super.key});

  @override
  State<ArchiveView> createState() => _ArchiveViewState();
}

class _ArchiveViewState extends State<ArchiveView> {
  final _db = Supabase.instance.client;
  String tab = 'Resident';
  List<dynamic> _items = [];
  bool _loading = true;

  static const _tabs = [
    'Resident',
    'Inventory',
    'Documents',
    'Blotter',
    'Announcements',
  ];

  @override
  void initState() {
    super.initState();
    _loadArchived();
  }

  String get _tableName {
    switch (tab) {
      case 'Inventory':
        return 'inventory_items';
      case 'Documents':
        return 'document_requests';
      case 'Blotter':
        return 'blotter_cases';
      case 'Announcements':
        return 'announcements';
      default:
        return 'residents';
    }
  }

  Future<void> _loadArchived() async {
    setState(() => _loading = true);
    try {
      final rows = await _db
          .from(_tableName)
          .select()
          .eq('is_archived', true)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        _items = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast('Failed to load archive: $e', isError: true);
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

  String _itemTitle(dynamic item) {
    switch (tab) {
      case 'Inventory':
        return '${item['item_code'] ?? ''} - ${item['name'] ?? ''}';
      case 'Documents':
        return '${item['control_number'] ?? ''} - ${item['requester_name'] ?? ''}';
      case 'Blotter':
        return '${item['blotter_number'] ?? ''} - ${item['complainant_name'] ?? ''}';
      case 'Announcements':
        return (item['title'] ?? '').toString();
      default:
        return (item['full_name'] ?? '').toString();
    }
  }

  String _itemDetails(dynamic item) {
    switch (tab) {
      case 'Inventory':
        return '${item['category'] ?? ''} · Qty: ${item['quantity'] ?? 0}';
      case 'Documents':
        return '${item['certificate_type'] ?? ''} (${item['status'] ?? ''})';
      case 'Blotter':
        return '${item['case_category'] ?? ''} (${item['status'] ?? ''})';
      case 'Announcements':
        return (item['category'] ?? 'General Advisory').toString();
      default:
        final status = (item['record_status'] ?? 'Archived').toString();
        final cause = (item['cause_of_death'] ?? '').toString();
        return cause.isNotEmpty ? '$status ($cause)' : status;
    }
  }

  Future<void> _restoreItem(dynamic item) async {
    try {
      final updates = <String, dynamic>{'is_archived': false};
      if (tab == 'Resident') {
        updates['status'] = 'Approved';
        updates['record_status'] = 'Active';
        updates['cause_of_death'] = '';
      }
      await _db.from(_tableName).update(updates).eq('id', item['id']);
      _toast('Record restored.');
      _loadArchived();
    } catch (e) {
      _toast('Could not restore record: $e', isError: true);
    }
  }

  Future<void> _deleteItem(dynamic item) async {
    final name = _itemTitle(item).trim();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Delete Permanently?',
          style: TextStyle(color: navy, fontWeight: FontWeight.w800),
        ),
        content: Text(
          name.isNotEmpty
              ? 'This will permanently delete "$name" from $tab archive. This action cannot be undone.'
              : 'This will permanently delete this record from $tab archive. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _db.from(_tableName).delete().eq('id', item['id']);
      if (!mounted) return;
      _toast('Record permanently deleted.');
      _loadArchived();
    } catch (e) {
      if (!mounted) return;
      _toast('Could not delete record: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) => ModuleScaffold(
    title: 'Archive',
    child: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _tabs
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
                      onSelected: (_) {
                        setState(() => tab = v);
                        _loadArchived();
                      },
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 12),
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
                flex: 1,
                child: Text(
                  'NO.',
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
                  'RECORD / NAME',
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
                  'DETAILS',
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
              : _items.isEmpty
              ? Center(
                  child: Text(
                    'No archived $tab records.',
                    style: const TextStyle(color: Colors.black54),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadArchived,
                  child: ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (context, i) {
                      final item = _items[i];
                      return Container(
                        height: 54,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: i.isEven
                              ? Colors.white
                              : const Color(0xFFF9F9F9),
                          border: const Border(bottom: BorderSide(color: line)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 1,
                              child: Text(
                                '${i + 1}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: Text(
                                  _itemTitle(item),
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
                              flex: 4,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: Text(
                                  _itemDetails(item),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _restoreItem(item),
                                    icon: const Icon(Icons.restore, size: 16),
                                    label: const Text(
                                      'Restore',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    tooltip: 'Delete permanently',
                                    onPressed: () => _deleteItem(item),
                                    icon: Icon(
                                      Icons.delete_outline,
                                      size: 18,
                                      color: Colors.red.shade700,
                                    ),
                                  ),
                                ],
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