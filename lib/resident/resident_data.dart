import 'package:supabase_flutter/supabase_flutter.dart';

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const weekdayShort = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

String fmtDate(DateTime d) => '${monthNames[d.month - 1]} ${d.day}, ${d.year}';

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class Announcement {
  const Announcement({
    required this.title,
    required this.content,
    required this.postedBy,
    required this.postedAt,
    this.attachmentName,
  });

  final String title, content, postedBy;
  final DateTime postedAt;
  final String? attachmentName;

  factory Announcement.fromMap(Map<String, dynamic> j) => Announcement(
        title: (j['title'] ?? '') as String,
        content: (j['content'] ?? '') as String,
        postedBy:
            (j['posted_by'] ?? j['postedBy'] ?? 'Barangay Official') as String,
        postedAt: DateTime.tryParse(
              (j['created_at'] ?? j['postedAt'] ?? '').toString(),
            ) ??
            DateTime.now(),
        attachmentName: (j['attachment_name'] ?? j['attachmentName']) as String?,
      );
}

class EventItem {
  const EventItem({
    required this.title,
    required this.date,
    this.time = '',
    this.location = '',
    this.description = '',
  });

  final String title, time, location, description;
  final DateTime date;

  factory EventItem.fromMap(Map<String, dynamic> j) {
    final raw = (j['event_date'] ?? j['date'] ?? '').toString();
    final d = DateTime.tryParse(raw) ?? DateTime.now();
    return EventItem(
      title: (j['title'] ?? '') as String,
      date: DateTime(d.year, d.month, d.day),
      time: (j['event_time'] ?? j['time'] ?? '') as String,
      location: (j['location'] ?? '') as String,
      description: (j['description'] ?? '') as String,
    );
  }
}

/// Public-safe inventory fields only (sensitive cost/supplier fields stay admin-only).
class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.location,
    required this.condition,
  });

  final String id, name, category, unit, location, condition;
  final int quantity;

  factory InventoryItem.fromMap(Map<String, dynamic> j) => InventoryItem(
        id: (j['item_code'] ?? j['id'] ?? '').toString(),
        name: (j['name'] ?? '') as String,
        category: (j['category'] ?? 'General') as String,
        quantity: ((j['available_quantity'] ?? j['quantity'] ?? 0) as num).toInt(),
        unit: (j['unit'] ?? 'pcs') as String,
        location:
            (j['location_or_holder'] ?? j['location'] ?? 'Barangay Hall')
                as String,
        condition: (j['condition'] ?? 'Good') as String,
      );
}

class CertificateInfo {
  const CertificateInfo({
    required this.name,
    required this.description,
    required this.requirements,
    this.fee = '',
    this.processingTime = '',
  });

  final String name, description, fee, processingTime;
  final List<String> requirements;

  factory CertificateInfo.fromMap(Map<String, dynamic> j) => CertificateInfo(
        name: (j['name'] ?? '') as String,
        description: (j['description'] ?? '') as String,
        requirements: ((j['requirements'] as List<dynamic>?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        fee: (j['fee'] ?? '') as String,
        processingTime:
            (j['processing_time'] ?? j['processingTime'] ?? '') as String,
      );
}

class Official {
  const Official({required this.name, required this.position});

  final String name, position;

  /// Converts "Ferdinand Tambio Ravelo" -> "assets/images/ferdinand_tambio_ravelo.jpg"
  String get photoAsset {
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    return 'assets/images/$slug.jpg';
  }

  static const String placeholderAsset = 'assets/images/official_placeholder.jpg';

  factory Official.fromMap(Map<String, dynamic> j) => Official(
        name: (j['full_name'] ?? j['name'] ?? '') as String,
        position: (j['position'] ?? '') as String,
      );
}

/// Read-only data provider connected to Supabase with fallback defaults.
class ResidentDataSource {
  SupabaseClient get _db => Supabase.instance.client;

  String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<List<Announcement>> announcements() async {
    try {
      final rows = await _db
          .from('announcements')
          .select()
          .eq('is_archived', false)
          .order('created_at', ascending: false);
      return (rows as List).map((e) => Announcement.fromMap(e)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<EventItem>> events() async {
    try {
      final rows = await _db
          .from('events')
          .select()
          .order('event_date', ascending: true);
      final items = (rows as List).map((e) => EventItem.fromMap(e)).toList();
      if (items.isEmpty) return const [];

      try {
        final archivedRows = await _db
            .from('announcements')
            .select('title, event_name, event_date')
            .eq('is_archived', true)
            .not('event_date', 'is', null);

        final archivedKeys = <String>{};
        for (final row in (archivedRows as List)) {
          final rawDate = row['event_date']?.toString();
          final parsedDate = rawDate != null ? DateTime.tryParse(rawDate) : null;
          if (parsedDate == null) continue;
          final dateKey = _ymd(parsedDate);
          final eventName = (row['event_name'] ?? '').toString().trim();
          final title = (row['title'] ?? '').toString().trim();
          if (eventName.isNotEmpty) {
            archivedKeys.add('$dateKey|${eventName.toLowerCase()}');
          }
          if (title.isNotEmpty) {
            archivedKeys.add('$dateKey|${title.toLowerCase()}');
          }
        }

        if (archivedKeys.isNotEmpty) {
          return items.where((ev) {
            final key = '${_ymd(ev.date)}|${ev.title.trim().toLowerCase()}';
            return !archivedKeys.contains(key);
          }).toList();
        }
      } catch (_) {}

      return items;
    } catch (_) {
      return const [];
    }
  }

  Future<List<InventoryItem>> inventory() async {
    try {
      final rows = await _db
          .from('inventory_items')
          .select(
              'id, item_code, name, category, quantity, available_quantity, unit, location_or_holder, condition')
          .eq('is_archived', false)
          .order('name', ascending: true);
      return (rows as List).map((e) => InventoryItem.fromMap(e)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<CertificateInfo>> certificates() async {
    try {
      final rows = await _db
          .from('certificates')
          .select()
          .order('name', ascending: true);
      final list =
          (rows as List).map((e) => CertificateInfo.fromMap(e)).toList();
      if (list.isNotEmpty) return list;
    } catch (_) {}
    return _defaultCertificates;
  }

  static int _positionRank(String pos) {
    final p = pos.toLowerCase();
    if (p.contains('punong') || p.contains('captain')) return 0;
    if (p.contains('secretary')) return 1;
    if (p.contains('treasurer')) return 2;
    if (p.contains('kagawad')) return 3;
    if (p.contains('sk')) return 4;
    return 5;
  }

  Future<List<Official>> officials() async {
    try {
      final rows = await _db
          .from('officials')
          .select('full_name, position')
          .eq('is_active', true);
      final list = (rows as List).map((e) => Official.fromMap(e)).toList()
        ..sort((a, b) {
          final rank =
              _positionRank(a.position).compareTo(_positionRank(b.position));
          return rank != 0 ? rank : a.name.compareTo(b.name);
        });
      if (list.isNotEmpty) return list;
    } catch (_) {}
    return const [
      Official(
        name: 'Barangay Poblacion II-B Council',
        position: 'Punong Barangay & Kagawads',
      ),
    ];
  }

  static const _defaultCertificates = [
    CertificateInfo(
      name: 'Barangay Clearance',
      description:
          'Certifies that you have no pending case or record in the barangay.',
      requirements: [
        'Valid ID',
        'Proof of residency',
        'Community tax certificate (cedula)',
      ],
      fee: 'Free',
      processingTime: 'Same day',
    ),
    CertificateInfo(
      name: 'Certificate of Residency',
      description: 'Confirms that you live in Barangay Poblacion II-B.',
      requirements: ['Valid ID', 'Proof of address'],
      fee: 'Free',
      processingTime: 'Same day',
    ),
    CertificateInfo(
      name: 'Certificate of Indigency',
      description:
          'For residents applying for financial or medical assistance.',
      requirements: ['Valid ID', 'Purpose of request'],
      fee: 'Free',
      processingTime: '1 working day',
    ),
    CertificateInfo(
      name: 'Business Clearance',
      description: 'Required to open or renew a business in the barangay.',
      requirements: ['Valid ID', 'DTI / business registration', 'Location sketch'],
      fee: 'Varies by business type',
      processingTime: '2–3 working days',
    ),
    CertificateInfo(
      name: 'Barangay ID',
      description: 'Official barangay identification card.',
      requirements: ['Proof of residency', '1x1 photo', 'Valid ID'],
      fee: 'Free',
      processingTime: '3–5 working days',
    ),
  ];
}

final residentData = ResidentDataSource();