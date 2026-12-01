import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../widgets/portal_widgets.dart';

class DocumentRequestsView extends StatefulWidget {
  const DocumentRequestsView({super.key});

  @override
  State<DocumentRequestsView> createState() => _DocumentRequestsViewState();
}

class _DocumentRequestsViewState extends State<DocumentRequestsView> {
  final _db = Supabase.instance.client;
  final _searchCtrl = TextEditingController();

  List<dynamic> _requests = [];
  List<dynamic> _certificates = [];
  List<dynamic> _residents = [];
  bool _loading = true;
  String _statusFilter = 'All';

  static const _statuses = [
    'All',
    'Pending',
    'Verified',
    'Ready for Pick-up',
    'Released',
    'Rejected',
  ];

  static const _paymentStatuses = [
    'Unpaid',
    'Paid at Municipal Hall',
    'Exempt (Indigent / First-Time Jobseeker)',
  ];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _db
            .from('document_requests')
            .select()
            .eq('is_archived', false)
            .order('created_at', ascending: false),
        _db.from('certificates').select().order('name', ascending: true),
        _db
            .from('residents')
            .select(
                'id, full_name, address, is_voter, is_resident_voter, mobile_number, birthdate, civil_status, citizenship')
            .eq('is_archived', false)
            .order('full_name', ascending: true),
      ]);

      if (!mounted) return;
      setState(() {
        _requests = results[0] as List;
        _certificates = results[1] as List;
        _residents = results[2] as List;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast('Failed to load document requests: $e', isError: true);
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
    if (raw == null || raw.isEmpty) return '—';
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  String _trackerLabel(dynamic req) {
    final status = (req['status'] ?? 'Pending').toString();
    if (status == 'Released' || status == 'Rejected') {
      return _fmtDate(req['target_release_date']?.toString());
    }
    final rawTarget = req['target_release_date']?.toString();
    final target = rawTarget != null ? DateTime.tryParse(rawTarget) : null;
    if (target == null) return '2-Day Standard';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(target.year, target.month, target.day);
    final diff = due.difference(today).inDays;

    if (diff < 0) return 'Overdue (${_fmtDate(rawTarget)})';
    if (diff == 0) return 'Due Today (${_fmtDate(rawTarget)})';
    if (diff == 1) return 'Due Tomorrow (${_fmtDate(rawTarget)})';
    return 'Due ${_fmtDate(rawTarget)}';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Verified':
        return Colors.blue.shade700;
      case 'Ready for Pick-up':
        return green;
      case 'Released':
        return Colors.teal.shade800;
      case 'Rejected':
        return Colors.red.shade700;
      default:
        return Colors.orange.shade800;
    }
  }

  Future<void> _archiveRequest(dynamic req) async {
    try {
      await _db
          .from('document_requests')
          .update({'is_archived': true})
          .eq('id', req['id']);
      _toast('Request moved to archive.');
      _loadAll();
    } catch (e) {
      _toast('Could not archive request: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = _requests.where((r) {
      final status = (r['status'] ?? 'Pending').toString();
      if (_statusFilter != 'All' && status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final ctrl = (r['control_number'] ?? '').toString().toLowerCase();
      final name = (r['requester_name'] ?? '').toString().toLowerCase();
      final cert = (r['certificate_type'] ?? '').toString().toLowerCase();
      return ctrl.contains(q) || name.contains(q) || cert.contains(q);
    }).toList();

    return ModuleScaffold(
      title: 'Document Request',
      child: Column(
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 250,
                height: 40,
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, size: 18),
                    hintText: 'Search control #, name, cert...',
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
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
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _statusFilter,
                    style: const TextStyle(fontSize: 12.5, color: navy),
                    items: _statuses
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _statusFilter = v);
                    },
                  ),
                ),
              ),
              PrimaryPillButton(
                label: '+ Walk-in Request',
                onPressed: _newWalkInDialog,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const TableHeader(
            ['CONTROL #', 'REQUESTER', 'CERTIFICATE', '2-DAY TRACKER', 'STATUS', 'ACTION'],
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No document requests found.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadAll,
                        child: ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, i) {
                            final r = filtered[i];
                            final ctrlNum =
                                (r['control_number'] ?? '—').toString();
                            final name =
                                (r['requester_name'] ?? '').toString();
                            final cert =
                                (r['certificate_type'] ?? '').toString();
                            final status =
                                (r['status'] ?? 'Pending').toString();
                            final isVerified =
                                r['is_verified_resident'] == true;
                            final isVoter = r['is_verified_voter'] == true;
                            final tracker = _trackerLabel(r);
                            final isOverdue = tracker.startsWith('Overdue');

                            return Container(
                              height: 56,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 18),
                              decoration: BoxDecoration(
                                color: i.isEven
                                    ? Colors.white
                                    : const Color(0xFFF9F9F9),
                                border: const Border(
                                  bottom: BorderSide(color: line),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ctrlNum,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: navy,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          isVerified
                                              ? (isVoter
                                                  ? 'Verified · Voter'
                                                  : 'Verified Resident')
                                              : 'Unverified / Walk-in',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: isVerified
                                                ? green
                                                : Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      cert,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      tracker,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isOverdue
                                            ? FontWeight.w700
                                            : FontWeight.normal,
                                        color: isOverdue
                                            ? Colors.red.shade700
                                            : Colors.black87,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: _statusColor(status)
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          status,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: _statusColor(status),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Row(
                                      children: [
                                        TextButton(
                                          onPressed: () => _processDialog(r),
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6),
                                            minimumSize: Size.zero,
                                          ),
                                          child: const Text('Process',
                                              style: TextStyle(fontSize: 12)),
                                        ),
                                        const Text('|',
                                            style: TextStyle(
                                                color: Colors.black26)),
                                        TextButton(
                                          onPressed: () => _archiveRequest(r),
                                          style: TextButton.styleFrom(
                                            foregroundColor:
                                                Colors.red.shade700,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 6),
                                            minimumSize: Size.zero,
                                          ),
                                          child: const Text('Archive',
                                              style: TextStyle(fontSize: 12)),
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

  void _newWalkInDialog() {
    final nameCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();

    dynamic matchedResident;
    String selectedCert = _certificates.isNotEmpty
        ? (_certificates.first['name'] ?? 'Barangay Clearance').toString()
        : 'Barangay Clearance';
    String paymentStatus = _paymentStatuses.first;
    final orCtrl = TextEditingController();
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final certList = _certificates.isNotEmpty
              ? _certificates
                  .map((c) => (c['name'] ?? '').toString())
                  .where((s) => s.isNotEmpty)
                  .toList()
              : [
                  'Barangay Clearance',
                  'Certificate of Residency',
                  'Certificate of Indigency',
                ];

          return AlertDialog(
            title: const Text('New Walk-in Document Request'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_residents.isNotEmpty) ...[
                      DropdownButtonFormField<dynamic>(
                        initialValue: matchedResident,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText:
                              'Quick Lookup: Registered Resident (Optional)',
                        ),
                        items: [
                          const DropdownMenuItem<dynamic>(
                            value: null,
                            child: Text('— Manual Entry / Non-listed —'),
                          ),
                          ..._residents.map(
                            (res) => DropdownMenuItem<dynamic>(
                              value: res,
                              child: Text(
                                '${res['full_name']} (${res['is_voter'] == true ? 'Voter' : 'Non-Voter'})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          setDialogState(() {
                            matchedResident = val;
                            if (val != null) {
                              nameCtrl.text =
                                  (val['full_name'] ?? '').toString();
                              addressCtrl.text =
                                  (val['address'] ?? '').toString();
                              contactCtrl.text =
                                  (val['mobile_number'] ?? '').toString();
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Requester Full Name *',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: addressCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Complete Address *',
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: contactCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Mobile / Contact Number',
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: certList.contains(selectedCert)
                          ? selectedCert
                          : certList.first,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Certificate Type *',
                      ),
                      items: certList
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => selectedCert = v);
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: purposeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Purpose (e.g., Employment, Scholarship, ID)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: paymentStatus,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Municipal Hall Payment Status',
                      ),
                      items: _paymentStatuses
                          .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => paymentStatus = v);
                      },
                    ),
                    if (paymentStatus == 'Paid at Municipal Hall') ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: orCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Official Receipt (OR) Number',
                        ),
                      ),
                    ],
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
                        if (nameCtrl.text.trim().isEmpty) return;
                        setDialogState(() => saving = true);

                        final due = DateTime.now().add(const Duration(days: 2));
                        final isoDue =
                            '${due.year}-${due.month.toString().padLeft(2, '0')}-${due.day.toString().padLeft(2, '0')}';

                        try {
                          await _db.from('document_requests').insert({
                            'resident_id': matchedResident?['id'],
                            'requester_name': nameCtrl.text.trim(),
                            'requester_address': addressCtrl.text.trim(),
                            'contact_number': contactCtrl.text.trim(),
                            'certificate_type': selectedCert,
                            'purpose': purposeCtrl.text.trim(),
                            'is_verified_resident': matchedResident != null,
                            'is_verified_voter':
                                matchedResident?['is_voter'] == true,
                            'payment_status': paymentStatus,
                            'or_number': orCtrl.text.trim(),
                            'target_release_date': isoDue,
                            'status': matchedResident != null
                                ? 'Verified'
                                : 'Pending',
                          });
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          _toast(
                              'Walk-in request recorded (2-day tracker started).');
                          _loadAll();
                        } catch (e) {
                          setDialogState(() => saving = false);
                          _toast('Failed to create request: $e', isError: true);
                        }
                      },
                child: Text(saving ? 'Saving...' : 'Submit Request'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _processDialog(dynamic req) {
    String status = (req['status'] ?? 'Pending').toString();
    if (!_statuses.contains(status) || status == 'All') status = 'Pending';

    String paymentStatus =
        (req['payment_status'] ?? _paymentStatuses.first).toString();
    if (!_paymentStatuses.contains(paymentStatus)) {
      paymentStatus = _paymentStatuses.first;
    }

    bool verifiedResident = req['is_verified_resident'] == true;
    bool verifiedVoter = req['is_verified_voter'] == true;
    final orCtrl =
        TextEditingController(text: (req['or_number'] ?? '').toString());
    final remarksCtrl =
        TextEditingController(text: (req['remarks'] ?? '').toString());
    bool saving = false;

    final reqName =
        (req['requester_name'] ?? '').toString().trim().toLowerCase();
    dynamic autoMatch;
    for (final res in _residents) {
      if ((res['full_name'] ?? '').toString().trim().toLowerCase() == reqName) {
        autoMatch = res;
        break;
      }
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Process Request · ${req['control_number'] ?? ''}'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Requester: ${req['requester_name'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text('Address: ${req['requester_address'] ?? '—'}'),
                  Text('Certificate: ${req['certificate_type'] ?? ''}'),
                  Text('Purpose: ${req['purpose'] ?? '—'}'),
                  Text(
                    '2-Day Target Release: ${_fmtDate(req['target_release_date']?.toString())}',
                  ),
                  const Divider(height: 20),
                  if (autoMatch != null && !verifiedResident)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: green.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.verified_user,
                              color: green, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Match found in Resident Profiling (${autoMatch['is_voter'] == true ? 'Registered Voter' : 'Non-Voter'}).',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setDialogState(() {
                                verifiedResident = true;
                                verifiedVoter = autoMatch['is_voter'] == true;
                                if (status == 'Pending') status = 'Verified';
                              });
                            },
                            child: const Text('Apply'),
                          ),
                        ],
                      ),
                    ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: verifiedResident,
                    onChanged: (v) =>
                        setDialogState(() => verifiedResident = v ?? false),
                    title: const Text('Verified Poblacion II-B Resident',
                        style: TextStyle(fontSize: 13)),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: verifiedVoter,
                    onChanged: (v) =>
                        setDialogState(() => verifiedVoter = v ?? false),
                    title: const Text('Verified Registered Voter',
                        style: TextStyle(fontSize: 13)),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Request Status'),
                    items: _statuses
                        .where((s) => s != 'All')
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => status = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: paymentStatus,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Municipal Hall Payment Status',
                    ),
                    items: _paymentStatuses
                        .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => paymentStatus = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: orCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Municipal Official Receipt (OR) #',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: remarksCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Official Remarks / Pick-up Notes',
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
                      setDialogState(() => saving = true);
                      final updates = <String, dynamic>{
                        'status': status,
                        'is_verified_resident': verifiedResident,
                        'is_verified_voter': verifiedVoter,
                        'payment_status': paymentStatus,
                        'or_number': orCtrl.text.trim(),
                        'remarks': remarksCtrl.text.trim(),
                      };
                      if (status == 'Released') {
                        updates['released_at'] =
                            DateTime.now().toIso8601String();
                      }

                      try {
                        await _db
                            .from('document_requests')
                            .update(updates)
                            .eq('id', req['id']);
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        _toast('Request updated to $status.');
                        _loadAll();
                      } catch (e) {
                        setDialogState(() => saving = false);
                        _toast('Update failed: $e', isError: true);
                      }
                    },
              child: Text(saving ? 'Updating...' : 'Save Changes'),
            ),
          ],
        ),
      ),
    );
  }
}