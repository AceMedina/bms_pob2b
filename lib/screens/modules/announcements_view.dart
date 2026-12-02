import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/portal_widgets.dart';

class AnnouncementsView extends StatefulWidget {
  final String postedBy;

  const AnnouncementsView({super.key, this.postedBy = 'Barangay Official'});

  @override
  State<AnnouncementsView> createState() => _AnnouncementsViewState();
}

class _AnnouncementsViewState extends State<AnnouncementsView> {
  final _db = Supabase.instance.client;
  final _searchCtrl = TextEditingController();

  List<dynamic> _posts = [];
  bool _loading = true;
  String _selectedCategory = 'All';

  static const _categories = [
    'General Advisory',
    'Barangay Assembly',
    'Health & Medical Mission',
    'Utility / Service Interruption',
    'Municipal / City Event',
    'Accomplishment',
  ];

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPosts() async {
    setState(() => _loading = true);
    try {
      final rows = await _db
          .from('announcements')
          .select()
          .eq('is_archived', false)
          .order('is_pinned', ascending: false)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        _posts = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast('Failed to load announcements: $e', isError: true);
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

  String _fmtDate(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  Future<void> _togglePin(dynamic post) async {
    final current = post['is_pinned'] == true;
    try {
      await _db
          .from('announcements')
          .update({'is_pinned': !current})
          .eq('id', post['id']);
      _toast(
        !current ? 'Announcement pinned to top.' : 'Announcement unpinned.',
      );
      _loadPosts();
    } catch (e) {
      _toast('Could not update pin status: $e', isError: true);
    }
  }

  Future<void> _archivePost(dynamic post) async {
    try {
      await _db
          .from('announcements')
          .update({'is_archived': true})
          .eq('id', post['id']);
      _toast('Announcement moved to archive.');
      _loadPosts();
    } catch (e) {
      _toast('Could not archive post: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = _posts.where((p) {
      final cat = (p['category'] ?? '').toString();
      if (_selectedCategory != 'All' && cat != _selectedCategory) return false;
      if (q.isEmpty) return true;
      final title = (p['title'] ?? '').toString().toLowerCase();
      final eventName = (p['event_name'] ?? '').toString().toLowerCase();
      final content = (p['content'] ?? '').toString().toLowerCase();
      return title.contains(q) || eventName.contains(q) || content.contains(q);
    }).toList();

    return ModuleScaffold(
      title: 'Announcements',
      child: Column(
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 260,
                height: 40,
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.white,
                    hintText: 'Search announcements...',
                    prefixIcon: const Icon(Icons.search, size: 18),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: line),
                    ),
                  ),
                ),
              ),
              Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: line),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedCategory,
                    style: const TextStyle(fontSize: 12.5, color: navy),
                    items: ['All', ..._categories]
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedCategory = v);
                    },
                  ),
                ),
              ),
              PrimaryPillButton(
                label: '+ Make Announcement',
                onPressed: () => _openFormDialog(),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                ? const Center(
                    child: Text(
                      'No announcements found.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadPosts,
                    child: ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final post = filtered[i];
                        final isPinned = post['is_pinned'] == true;
                        final title = (post['title'] ?? '').toString();
                        final eventName = (post['event_name'] ?? '').toString();
                        final category =
                            (post['category'] ?? 'General Advisory').toString();
                        final content = (post['content'] ?? '').toString();
                        final eventDate = _fmtDate(
                          post['event_date']?.toString(),
                        );
                        final createdAt = _fmtDate(
                          post['created_at']?.toString(),
                        );
                        final postedBy = (post['posted_by'] ?? 'Barangay Staff')
                            .toString();

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(
                              color: isPinned
                                  ? navy.withValues(alpha: 0.45)
                                  : line,
                              width: isPinned ? 1.4 : 1,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (isPinned) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.shade100,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.push_pin,
                                            size: 12,
                                            color: Colors.amber.shade900,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'PINNED',
                                            style: TextStyle(
                                              color: Colors.amber.shade900,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: navy.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      category,
                                      style: const TextStyle(
                                        color: navy,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (eventDate.isNotEmpty) ...[
                                    const SizedBox(width: 10),
                                    const Icon(
                                      Icons.event,
                                      size: 14,
                                      color: green,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Event: $eventDate',
                                      style: const TextStyle(
                                        color: green,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  IconButton(
                                    tooltip: isPinned
                                        ? 'Unpin announcement'
                                        : 'Pin to top',
                                    icon: Icon(
                                      isPinned
                                          ? Icons.push_pin
                                          : Icons.push_pin_outlined,
                                      size: 19,
                                      color: isPinned
                                          ? Colors.amber.shade800
                                          : Colors.black54,
                                    ),
                                    onPressed: () => _togglePin(post),
                                  ),
                                  IconButton(
                                    tooltip: 'Edit announcement',
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 19,
                                      color: navy,
                                    ),
                                    onPressed: () =>
                                        _openFormDialog(existing: post),
                                  ),
                                  IconButton(
                                    tooltip: 'Archive announcement',
                                    icon: const Icon(
                                      Icons.archive_outlined,
                                      size: 19,
                                      color: Colors.black54,
                                    ),
                                    onPressed: () => _archivePost(post),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                title,
                                style: const TextStyle(
                                  color: navy,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (eventName.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  eventName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 2),
                              Text(
                                'Posted by $postedBy · $createdAt',
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 11.5,
                                ),
                              ),
                              if (content.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  content,
                                  style: const TextStyle(
                                    height: 1.45,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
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

  void _openFormDialog({dynamic existing}) {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(
      text: isEdit ? (existing['title'] ?? '').toString() : '',
    );
    final eventNameCtrl = TextEditingController(
      text: isEdit ? (existing['event_name'] ?? '').toString() : '',
    );
    final contentCtrl = TextEditingController(
      text: isEdit ? (existing['content'] ?? '').toString() : '',
    );
    final locationCtrl = TextEditingController(text: 'Barangay Hall');
    final timeCtrl = TextEditingController();

    final existingCat = isEdit ? (existing['category'] ?? '').toString() : '';
    String category = _categories.contains(existingCat)
        ? existingCat
        : _categories.first;

    DateTime? eventDate = isEdit && existing['event_date'] != null
        ? DateTime.tryParse(existing['event_date'].toString())
        : null;
    bool isPinned = isEdit && existing['is_pinned'] == true;
    bool syncToCalendar = !isEdit;
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Edit Announcement' : 'Make Announcement'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Title *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: eventNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Event Name (Optional)',
                      hintText: 'e.g., Barangay Assembly / Medical Mission',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(
                            eventDate == null
                                ? 'Select Event Date (Optional)'
                                : 'Date: ${eventDate!.year}-${eventDate!.month.toString().padLeft(2, '0')}-${eventDate!.day.toString().padLeft(2, '0')}',
                          ),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: eventDate ?? DateTime.now(),
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setDialogState(() => eventDate = picked);
                            }
                          },
                        ),
                      ),
                      if (eventDate != null)
                        IconButton(
                          tooltip: 'Clear date',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () =>
                              setDialogState(() => eventDate = null),
                        ),
                    ],
                  ),
                  if (eventDate != null && !isEdit) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: timeCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Event Time (Optional)',
                              hintText: 'e.g., 8:00 AM',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: locationCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Location',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: syncToCalendar,
                      onChanged: (v) =>
                          setDialogState(() => syncToCalendar = v ?? true),
                      title: const Text(
                        'Also post to Resident Calendar of Events',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextField(
                    controller: contentCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Details / Content',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isPinned,
                    onChanged: (v) => setDialogState(() => isPinned = v),
                    title: const Text(
                      'Pin announcement to top',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final title = titleCtrl.text.trim();
                      if (title.isEmpty) {
                        _toast(
                          'Please enter an announcement title.',
                          isError: true,
                        );
                        return;
                      }
                      setDialogState(() => saving = true);

                      final isoDate = eventDate == null
                          ? null
                          : '${eventDate!.year}-${eventDate!.month.toString().padLeft(2, '0')}-${eventDate!.day.toString().padLeft(2, '0')}';

                      final payload = {
                        'title': title,
                        'event_name': eventNameCtrl.text.trim(),
                        'category': category,
                        'content': contentCtrl.text.trim(),
                        'event_date': isoDate,
                        'is_pinned': isPinned,
                      };

                      try {
                        if (isEdit) {
                          await _db
                              .from('announcements')
                              .update(payload)
                              .eq('id', existing['id']);
                        } else {
                          await _db.from('announcements').insert({
                            ...payload,
                            'posted_by': widget.postedBy,
                          });

                          if (isoDate != null && syncToCalendar) {
                            await _db.from('events').insert({
                              'title': eventNameCtrl.text.trim().isNotEmpty
                                  ? eventNameCtrl.text.trim()
                                  : title,
                              'event_date': isoDate,
                              'event_time': timeCtrl.text.trim(),
                              'location': locationCtrl.text.trim().isEmpty
                                  ? 'Barangay Hall'
                                  : locationCtrl.text.trim(),
                              'description': contentCtrl.text.trim(),
                            });
                          }
                        }

                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        _toast(
                          isEdit
                              ? 'Announcement updated!'
                              : 'Announcement published!',
                        );
                        _loadPosts();
                      } catch (e) {
                        setDialogState(() => saving = false);
                        _toast('Error saving announcement: $e', isError: true);
                      }
                    },
              child: Text(
                saving ? 'Saving...' : (isEdit ? 'Save Changes' : 'Publish'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
