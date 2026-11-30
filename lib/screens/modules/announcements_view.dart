import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../widgets/portal_widgets.dart';

class AnnouncementsView extends StatefulWidget {
  final String postedBy;

  const AnnouncementsView({
    super.key,
    this.postedBy = 'Barangay Official',
  });

  @override
  State<AnnouncementsView> createState() => _AnnouncementsViewState();
}

class _AnnouncementsViewState extends State<AnnouncementsView> {
  final _db = Supabase.instance.client;
  List<dynamic> _posts = [];
  bool _loading = true;
  String _search = '';
  String _selectedCategory = 'All';

  static const _categories = [
    'Barangay Assembly',
    'Municipal Event',
    'City Celebration',
    'Accomplishment',
    'General Advisory',
  ];

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    setState(() => _loading = true);
    try {
      final rows = await _db
          .from('announcements')
          .select()
          .eq('is_archived', false)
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
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  Future<void> _archivePost(String id) async {
    try {
      await _db.from('announcements').update({'is_archived': true}).eq('id', id);
      _toast('Announcement moved to archive.');
      _loadPosts();
    } catch (e) {
      _toast('Could not archive post: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.trim().toLowerCase();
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
                child: TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    hintText: 'Search announcements...',
                    prefixIcon: const Icon(Icons.search, size: 18),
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
                onPressed: _compose,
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
                            final title = (post['title'] ?? '').toString();
                            final eventName = (post['event_name'] ?? '').toString();
                            final category = (post['category'] ?? 'General Advisory').toString();
                            final content = (post['content'] ?? '').toString();
                            final eventDate = _fmtDate(post['event_date']?.toString());
                            final createdAt = _fmtDate(post['created_at']?.toString());
                            final postedBy = (post['posted_by'] ?? '').toString();
                            final imageUrl = (post['image_url'] ?? '').toString();

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(color: line),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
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
                                        const SizedBox(width: 8),
                                        const Icon(Icons.event, size: 14, color: green),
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
                                        tooltip: 'Archive announcement',
                                        icon: const Icon(
                                          Icons.archive_outlined,
                                          size: 20,
                                          color: Colors.black54,
                                        ),
                                        onPressed: () => _archivePost(post['id'].toString()),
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
                                        color: Colors.black54, fontSize: 11.5),
                                  ),
                                  if (content.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(content, style: const TextStyle(height: 1.4)),
                                  ],
                                  if (imageUrl.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(
                                        imageUrl,
                                        height: 160,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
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

  void _compose() {
    final titleCtrl = TextEditingController();
    final eventNameCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    final imageUrlCtrl = TextEditingController();
    final locationCtrl = TextEditingController(text: 'Barangay Hall');
    final timeCtrl = TextEditingController();

    String category = _categories.first;
    DateTime? eventDate;
    bool syncToCalendar = true;
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Make Announcement'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: eventNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Event Name (Optional)',
                      hintText: 'e.g., DAPC Celebration / Barangay Assembly',
                    ),
                  ),
                  const SizedBox(height: 10),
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
                          onPressed: () => setDialogState(() => eventDate = null),
                        ),
                    ],
                  ),
                  if (eventDate != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: timeCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Event Time (Optional)',
                              hintText: 'e.g., 8:00 AM',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: locationCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Location',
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
                  const SizedBox(height: 8),
                  TextField(
                    controller: contentCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Details / Content',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: imageUrlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Cover Image URL (Optional)',
                      hintText: 'https://...',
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
                      if (title.isEmpty) return;
                      setDialogState(() => saving = true);

                      final isoDate = eventDate == null
                          ? null
                          : '${eventDate!.year}-${eventDate!.month.toString().padLeft(2, '0')}-${eventDate!.day.toString().padLeft(2, '0')}';

                      try {
                        await _db.from('announcements').insert({
                          'title': title,
                          'event_name': eventNameCtrl.text.trim(),
                          'category': category,
                          'content': contentCtrl.text.trim(),
                          'event_date': isoDate,
                          'image_url': imageUrlCtrl.text.trim().isEmpty
                              ? null
                              : imageUrlCtrl.text.trim(),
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

                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        _toast('Announcement published!');
                        _loadPosts();
                      } catch (e) {
                        setDialogState(() => saving = false);
                        _toast('Error publishing: $e', isError: true);
                      }
                    },
              child: Text(saving ? 'Publishing...' : 'Publish'),
            ),
          ],
        ),
      ),
    );
  }
}