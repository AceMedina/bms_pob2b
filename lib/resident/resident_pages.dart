import 'package:flutter/material.dart';
import '../widgets/portal_widgets.dart';
import 'resident_data.dart';
import 'resident_shell.dart';

// 1. ANNOUNCEMENTS PAGE
class AnnouncementsPage extends StatelessWidget {
  const AnnouncementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Announcements',
      child: DataPage<Announcement>(
        load: residentData.announcements,
        builder: (context, items) => _AnnouncementList(items: items),
      ),
    );
  }
}

class _AnnouncementList extends StatefulWidget {
  const _AnnouncementList({required this.items});
  final List<Announcement> items;

  @override
  State<_AnnouncementList> createState() => _AnnouncementListState();
}

class _AnnouncementListState extends State<_AnnouncementList> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();
    final list = widget.items
        .where((a) =>
            q.isEmpty ||
            a.title.toLowerCase().contains(q) ||
            a.content.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => b.postedAt.compareTo(a.postedAt));

    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: SearchField(
            hint: 'Search announcements',
            onChanged: (v) => setState(() => query = v),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: list.isEmpty
              ? const EmptyState('No announcements to show')
              : ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final a = list[i];
                    return WhiteCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.title,
                            style: const TextStyle(
                              color: navy,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a.postedBy.isEmpty
                                ? fmtDate(a.postedAt)
                                : '${a.postedBy} · ${fmtDate(a.postedAt)}',
                            style: const TextStyle(
                                color: Colors.black54, fontSize: 12),
                          ),
                          const SizedBox(height: 10),
                          Text(a.content, style: const TextStyle(height: 1.4)),
                          if (a.attachmentName != null) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.attach_file,
                                    size: 16, color: Colors.black54),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(a.attachmentName!,
                                      style: const TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// 2. CALENDAR OF EVENTS PAGE
class CalendarPage extends StatelessWidget {
  const CalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Calendar of Events',
      child: DataPage<EventItem>(
        load: residentData.events,
        builder: (context, events) => _CalendarView(events: events),
      ),
    );
  }
}

class _CalendarView extends StatefulWidget {
  const _CalendarView({required this.events});
  final List<EventItem> events;

  @override
  State<_CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<_CalendarView> {
  late DateTime month;
  late DateTime selected;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    selected = DateTime(n.year, n.month, n.day);
    month = DateTime(n.year, n.month);
  }

  List<EventItem> _on(DateTime d) =>
      widget.events.where((e) => sameDay(e.date, d)).toList();

  void _shift(int delta) =>
      setState(() => month = DateTime(month.year, month.month + delta));

  @override
  Widget build(BuildContext context) {
    final calendar = _calendarCard();
    final side = _sidePanel();
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 900) {
        return SingleChildScrollView(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: calendar),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: side),
            ],
          ),
        );
      }
      return SingleChildScrollView(
        child: Column(children: [calendar, const SizedBox(height: 16), side]),
      );
    });
  }

  Widget _calendarCard() {
    final lead = DateTime(month.year, month.month, 1).weekday % 7;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final today = DateTime.now();

    return WhiteCard(
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => _shift(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${monthNames[month.month - 1]} ${month.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: navy,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _shift(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final d in weekdayShort)
                Expanded(
                  child: Center(
                    child: Text(
                      d,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: lead + days,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) {
              if (index < lead) return const SizedBox.shrink();
              final date = DateTime(month.year, month.month, index - lead + 1);
              final isSelected = sameDay(date, selected);
              final isToday = sameDay(date, today);
              final hasEvent = _on(date).isNotEmpty;
              return Padding(
                padding: const EdgeInsets.all(2),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => selected = date),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected ? navy : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: isToday && !isSelected
                          ? Border.all(color: navy)
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${date.day}',
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight:
                                isToday ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasEvent
                                ? (isSelected ? Colors.white : green)
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _sidePanel() {
    final today = DateTime.now();
    final startOfToday = DateTime(today.year, today.month, today.day);
    final upcoming = widget.events
        .where((e) => !e.date.isBefore(startOfToday))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final onSelected = _on(selected);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(fmtDate(selected)),
        if (onSelected.isEmpty)
          const WhiteCard(
            child: Text('No events on this day.',
                style: TextStyle(color: Colors.black54)),
          )
        else
          for (final e in onSelected) _EventTile(e),
        const SizedBox(height: 16),
        _heading('Upcoming events'),
        if (upcoming.isEmpty)
          const WhiteCard(
            child: Text('No upcoming events.',
                style: TextStyle(color: Colors.black54)),
          )
        else
          for (final e in upcoming.take(6)) _EventTile(e),
      ],
    );
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text.toUpperCase(),
          style: const TextStyle(
            color: navy,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      );
}

class _EventTile extends StatelessWidget {
  const _EventTile(this.e);
  final EventItem e;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (e.time.isNotEmpty) e.time,
      if (e.location.isNotEmpty) e.location,
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: WhiteCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                gradient: residentGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  Text(
                    monthNames[e.date.month - 1].substring(0, 3).toUpperCase(),
                    style: const TextStyle(color: Colors.white70, fontSize: 10),
                  ),
                  Text(
                    '${e.date.day}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  if (details.isNotEmpty)
                    Text(details,
                        style: const TextStyle(
                            color: Colors.black54, fontSize: 12)),
                  if (e.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(e.description, style: const TextStyle(fontSize: 13)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 3. INVENTORY PAGE
const _allCategories = 'All Categories';

class InventoryPage extends StatelessWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Inventory',
      child: DataPage<InventoryItem>(
        load: residentData.inventory,
        builder: (context, items) => _InventoryList(items: items),
      ),
    );
  }
}

class _InventoryList extends StatefulWidget {
  const _InventoryList({required this.items});
  final List<InventoryItem> items;

  @override
  State<_InventoryList> createState() => _InventoryListState();
}

class _InventoryListState extends State<_InventoryList> {
  String query = '';
  String category = _allCategories;

  static const _labels = ['ID', 'ITEM', 'CATEGORY', 'QTY', 'LOCATION', 'CONDITION'];
  static const _flex = [2, 4, 3, 2, 3, 2];

  List<String> _cells(InventoryItem i) => [
        i.id,
        i.name,
        i.category,
        '${i.quantity} ${i.unit}'.trim(),
        i.location,
        i.condition,
      ];

  @override
  Widget build(BuildContext context) {
    final categories = [
      _allCategories,
      ...({for (final i in widget.items) i.category}.toList()..sort()),
    ];
    final current = categories.contains(category) ? category : _allCategories;
    final q = query.trim().toLowerCase();
    final list = widget.items.where((i) {
      if (current != _allCategories && i.category != current) return false;
      return q.isEmpty ||
          i.name.toLowerCase().contains(q) ||
          i.id.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SearchField(
                hint: 'Search items',
                onChanged: (v) => setState(() => query = v),
              ),
              CategoryDropdown(
                value: current,
                items: categories,
                onChanged: (v) => setState(() => category = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: list.isEmpty
              ? const EmptyState('No items found')
              : LayoutBuilder(
                  builder: (context, c) =>
                      c.maxWidth >= 700 ? _table(list) : _cards(list),
                ),
        ),
      ],
    );
  }

  Widget _table(List<InventoryItem> list) {
    Widget row(Color bg, List<Widget> cells, double height) => Container(
          height: height,
          color: bg,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (var i = 0; i < cells.length; i++)
                Expanded(
                  flex: _flex[i],
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: cells[i],
                    ),
                  ),
                ),
            ],
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
      ),
      child: Column(
        children: [
          row(
            const Color(0xFFFAFAFA),
            [
              for (final l in _labels)
                Text(l,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    )),
            ],
            40,
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (context, i) => row(
                i.isEven ? Colors.white : const Color(0xFFF9F9F9),
                [
                  for (final s in _cells(list[i]))
                    Text(s, overflow: TextOverflow.ellipsis),
                ],
                52,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cards(List<InventoryItem> list) {
    return ListView.separated(
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final it = list[i];
        return WhiteCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(it.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                  Text('${it.quantity} ${it.unit}'.trim(),
                      style: const TextStyle(
                          color: navy, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [it.id, it.category, it.location, it.condition]
                    .where((s) => s.isNotEmpty)
                    .join(' · '),
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }
}

// 4. CERTIFICATES PAGE
class CertificatesPage extends StatelessWidget {
  const CertificatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Available Certificates',
      child: DataPage<CertificateInfo>(
        load: residentData.certificates,
        builder: (context, items) {
          if (items.isEmpty) return const EmptyState('No certificates listed');
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final c = items[i];
              return WhiteCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.description_outlined, color: navy),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            c.name,
                            style: const TextStyle(
                              color: navy,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (c.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(c.description, style: const TextStyle(height: 1.4)),
                    ],
                    if (c.requirements.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const Text('Requirements',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13)),
                      const SizedBox(height: 4),
                      for (final r in c.requirements)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('•  '),
                              Expanded(child: Text(r)),
                            ],
                          ),
                        ),
                    ],
                    if (c.fee.isNotEmpty || c.processingTime.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (c.fee.isNotEmpty)
                            _chip(Icons.payments_outlined, 'Fee: ${c.fee}'),
                          if (c.processingTime.isNotEmpty)
                            _chip(Icons.schedule,
                                'Processing: ${c.processingTime}'),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _chip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: navy),
            const SizedBox(width: 6),
            Flexible(child: Text(text, style: const TextStyle(fontSize: 12))),
          ],
        ),
      );
}

// 5. ABOUT THE BARANGAY PAGE
class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  late final Future<List<Official>> _officials = residentData.officials();

  @override
  Widget build(BuildContext context) {
    final compact = isCompact(context);
    return PageFrame(
      title: 'About the Barangay',
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WhiteCard(
              padding: EdgeInsets.all(compact ? 14 : 20),
              child: Row(
                children: [
                  Seal(size: compact ? 64 : 88),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BARANGAY POBLACION II-B',
                          style: TextStyle(
                            color: navy,
                            fontSize: compact ? 16 : 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Serving our community with transparency and care.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'BARANGAY OFFICIALS',
              style: TextStyle(
                color: navy,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            FutureBuilder<List<Official>>(
              future: _officials,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final officials = snap.data ?? const <Official>[];
                if (officials.isEmpty) {
                  return const WhiteCard(child: Text('No officials listed.'));
                }
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final o in officials)
                      Container(
                        width: 230,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: line),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            _OfficialAvatar(official: o),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(o.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  Text(o.position,
                                      style: const TextStyle(
                                          color: Colors.black54, fontSize: 12)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _OfficialAvatar extends StatelessWidget {
  const _OfficialAvatar({required this.official});
  final Official official;

  Widget _iconFallback() => Container(
        width: 48,
        height: 48,
        decoration: const BoxDecoration(
          gradient: residentGradient,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.person, color: Colors.white),
      );

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: SizedBox(
        width: 48,
        height: 48,
        child: Image.asset(
          official.photoAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(
            Official.placeholderAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _iconFallback(),
          ),
        ),
      ),
    );
  }
}