import 'package:flutter/material.dart';
import '../../widgets/portal_widgets.dart';

class AnnouncementsView extends StatefulWidget {
  const AnnouncementsView({super.key});

  @override
  State<AnnouncementsView> createState() => _AnnouncementsViewState();
}

class _AnnouncementsViewState extends State<AnnouncementsView> {
  final posts = <String>['Community announcement'];

  @override
  Widget build(BuildContext context) => ModuleScaffold(
        title: 'Announcements',
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                PrimaryPillButton(
                  label: '+ Make Announcement',
                  onPressed: _compose,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: posts
                    .map(
                      (post) => Card(
                        child: ListTile(
                          leading:
                              const Icon(Icons.campaign_outlined, color: navy),
                          title: Text(post),
                          subtitle: const Text('Announcement Board'),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      );

  void _compose() {
    final title = TextEditingController();
    final body = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Make Announcement'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                controller: body,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Announcement content'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (title.text.trim().isNotEmpty) {
                setState(() => posts.insert(0, title.text.trim()));
              }
              Navigator.pop(context);
            },
            child: const Text('Publish'),
          ),
        ],
      ),
    );
  }
}