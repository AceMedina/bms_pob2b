import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/certificate_pdf_service.dart';
import '../../widgets/certificate_preview_dialog.dart';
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
  String? _punongBarangay;
  String? _barangaySecretary;
  String? _healthWorker;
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
        _db
            .from('officials')
            .select('full_name, position')
            .eq('is_active', true),
      ]);

      String? captain;
      String? secretary;
      String? healthWorker;
      for (final off in (results[3] as List)) {
        final pos = (off['position'] ?? '').toString().toLowerCase();
        final name = (off['full_name'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        if (pos.contains('punong barangay') || pos.contains('captain')) {
          captain ??= name;
        } else if (pos.contains('secretary')) {
          secretary ??= name;
        } else if (pos.contains('health') ||
            pos.contains('bhw') ||
            pos.contains('medical')) {
          healthWorker ??= name;
        }
      }

      if (!mounted) return;
      setState(() {
        _requests = results[0] as List;
        _certificates = results[1] as List;
        _residents = results[2] as List;
        _punongBarangay = captain;
        _barangaySecretary = secretary;
        _healthWorker = healthWorker;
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

  dynamic _findLinkedResident(dynamic req) {
    final resId = req['resident_id'];
    if (resId != null) {
      for (final res in _residents) {
        if (res['id'] == resId) return res;
      }
    }
    final reqName =
        (req['requester_name'] ?? '').toString().trim().toLowerCase();
    if (reqName.isNotEmpty) {
      for (final res in _residents) {
        if ((res['full_name'] ?? '').toString().trim().toLowerCase() ==
            reqName) {
          return res;
        }
      }
    }
    return null;
  }

  int? _computeAge(String? rawBirthdate) {
    if (rawBirthdate == null || rawBirthdate.isEmpty) return null;
    final dob = DateTime.tryParse(rawBirthdate);
    if (dob == null) return null;
    final now = DateTime.now();
    int age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age >= 0 ? age : null;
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

  String _fmtLongDate(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final d = DateTime.tryParse(raw);
    if (d == null) return raw;
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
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

  void _openPrintPreview(dynamic req, {String? overridePurpose}) {
    final linkedRes = _findLinkedResident(req);
    final rawDetails = req['certificate_details'];
    final details = rawDetails is Map
        ? Map<String, dynamic>.from(rawDetails)
        : <String, dynamic>{};

    // Backfill birthdate & age from resident profile if not explicitly entered
    final rawDob = linkedRes?['birthdate']?.toString();
    if ((details['birthdate'] ?? '').toString().trim().isEmpty &&
        rawDob != null &&
        rawDob.isNotEmpty) {
      details['birthdate'] = _fmtLongDate(rawDob);
    }
    if ((details['age'] ?? '').toString().trim().isEmpty) {
      final age = _computeAge(rawDob);
      if (age != null) details['age'] = '$age';
    }

    showDialog(
      context: context,
      builder: (_) => CertificatePreviewDialog(
        certificateType:
            (req['certificate_type'] ?? 'Barangay Clearance').toString(),
        requesterName: (req['requester_name'] ?? '').toString(),
        requesterAddress: (req['requester_address'] ?? '').toString(),
        purpose: overridePurpose ?? (req['purpose'] ?? '').toString(),
        controlNumber: (req['control_number'] ?? '').toString(),
        details: details,
        punongBarangay: _punongBarangay,
        barangaySecretary: _barangaySecretary,
        healthWorker: _healthWorker,
      ),
    );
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
                label: '+ New Request',
                onPressed: _newRequestDialog,
              ),
            ],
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
                  flex: 3,
                  child: Text(
                    'CONTROL #',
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
                    'REQUESTER',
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
                    'CERTIFICATE',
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
                    '2-DAY TRACKER',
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
                  flex: 2,
                  child: Text(
                    'STATUS',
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
                            final linkedRes = _findLinkedResident(r);
                            final isVerified =
                                r['is_verified_resident'] == true ||
                                    linkedRes != null;
                            final isVoter = linkedRes?['is_voter'] == true;
                            final tracker = _trackerLabel(r);
                            final isOverdue = tracker.startsWith('Overdue');
                            final canPrint = status == 'Verified' ||
                                status == 'Ready for Pick-up' ||
                                status == 'Released';

                            return Container(
                              height: 58,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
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
                                    flex: 3,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      child: Text(
                                        ctrlNum,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: navy,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 4,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Text(
                                            name,
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            isVerified
                                                ? (isVoter
                                                    ? 'Registered · Voter'
                                                    : 'Registered Resident')
                                                : 'Unlisted Resident',
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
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
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6),
                                      child: Text(
                                        cert,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      child: Text(
                                        tracker,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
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
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: _statusColor(status)
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          status,
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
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
                                    flex: 3,
                                    child: Center(
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            TextButton(
                                              onPressed: () =>
                                                  _processDialog(r),
                                              style: TextButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6),
                                                minimumSize: Size.zero,
                                              ),
                                              child: const Text('Process',
                                                  style:
                                                      TextStyle(fontSize: 12)),
                                            ),
                                            if (canPrint) ...[
                                              const Text('|',
                                                  style: TextStyle(
                                                      color: Colors.black26)),
                                              TextButton(
                                                onPressed: () =>
                                                    _openPrintPreview(r),
                                                style: TextButton.styleFrom(
                                                  foregroundColor: green,
                                                  padding: const EdgeInsets
                                                      .symmetric(horizontal: 6),
                                                  minimumSize: Size.zero,
                                                ),
                                                child: const Text('Print',
                                                    style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700)),
                                              ),
                                            ],
                                            const Text('|',
                                                style: TextStyle(
                                                    color: Colors.black26)),
                                            TextButton(
                                              onPressed: () =>
                                                  _archiveRequest(r),
                                              style: TextButton.styleFrom(
                                                foregroundColor:
                                                    Colors.red.shade700,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6),
                                                minimumSize: Size.zero,
                                              ),
                                              child: const Text('Archive',
                                                  style:
                                                      TextStyle(fontSize: 12)),
                                            ),
                                          ],
                                        ),
                                      ),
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

  List<Widget> _buildDynamicFields({
    required CertificateTemplateKind kind,
    required TextEditingController businessNameCtrl,
    required TextEditingController businessNatureCtrl,
    required TextEditingController ctcNoCtrl,
    required TextEditingController ctcIssuedOnCtrl,
    required TextEditingController ageCtrl,
    required TextEditingController occupationCtrl,
    required TextEditingController incomeCtrl,
    required TextEditingController residencySinceCtrl,
    required TextEditingController yearsResidingCtrl,
    required TextEditingController dobCtrl,
    required TextEditingController pobCtrl,
    required TextEditingController genderCtrl,
    required TextEditingController relationshipCtrl,
    required TextEditingController repNameCtrl,
    required TextEditingController minorNameCtrl,
    required TextEditingController minorAgeCtrl,
    required TextEditingController partnerNameCtrl,
    required TextEditingController cohabSinceCtrl,
  }) {
    final fields = <Widget>[];

    switch (kind) {
      case CertificateTemplateKind.businessPermit:
        fields.addAll([
          TextField(
            controller: businessNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Business Name (per DTI Registration) *',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: businessNatureCtrl,
            decoration: const InputDecoration(
              labelText: 'Nature of Business (e.g., Sari-Sari Store, Eatery) *',
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: ctcNoCtrl,
                  decoration: const InputDecoration(labelText: 'CTC No.'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: ctcIssuedOnCtrl,
                  decoration: const InputDecoration(
                    labelText: 'CTC Date Issued (e.g., Jan. 15, 2026)',
                  ),
                ),
              ),
            ],
          ),
        ]);
        break;

      case CertificateTemplateKind.attestation:
        fields.addAll([
          Row(
            children: [
              SizedBox(
                width: 100,
                child: TextField(
                  controller: ageCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Age *'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: occupationCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Occupation (e.g., Driver, Vendor) *',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: incomeCtrl,
            decoration: const InputDecoration(
              labelText: 'Monthly Income in PHP (e.g., 6,000.00) *',
            ),
          ),
        ]);
        break;

      case CertificateTemplateKind.residency:
        fields.add(
          TextField(
            controller: residencySinceCtrl,
            decoration: const InputDecoration(
              labelText: 'Residing in Poblacion II-B Since (Year, e.g., 2021) *',
            ),
          ),
        );
        break;

      case CertificateTemplateKind.firstTimeJobSeeker:
        fields.add(
          TextField(
            controller: yearsResidingCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Years Residing in Poblacion II-B (e.g., 5) *',
            ),
          ),
        );
        break;

      case CertificateTemplateKind.comelec:
        fields.addAll([
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: dobCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Date of Birth (e.g., AUGUST 7, 1965) *',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 130,
                child: TextField(
                  controller: genderCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Gender *',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: pobCtrl,
            decoration: const InputDecoration(
              labelText: 'Place of Birth (e.g., IMUS, CAVITE) *',
            ),
          ),
        ]);
        break;

      case CertificateTemplateKind.centenarianHealth:
        fields.addAll([
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: dobCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Grantee Date of Birth (e.g., March 13, 1946) *',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 100,
                child: TextField(
                  controller: ageCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Age *'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: repNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Representative / Claimant Name *',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 150,
                child: TextField(
                  controller: relationshipCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Relationship (e.g., Sister) *',
                  ),
                ),
              ),
            ],
          ),
        ]);
        break;

      case CertificateTemplateKind.guardianship:
        fields.add(
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: minorNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Minor / Ward Full Name *',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 110,
                child: TextField(
                  controller: minorAgeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Minor Age *'),
                ),
              ),
            ],
          ),
        );
        break;

      case CertificateTemplateKind.cohabitation:
        fields.addAll([
          TextField(
            controller: partnerNameCtrl,
            decoration: const InputDecoration(
              labelText: 'Partner / Spouse Full Name *',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: cohabSinceCtrl,
            decoration: const InputDecoration(
              labelText: 'Living Together Since (Year, e.g., 2020) *',
            ),
          ),
        ]);
        break;

      default:
        break;
    }

    if (fields.isEmpty) return const [];

    return [
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F7FB),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: navy.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.article_outlined, size: 16, color: navy),
                SizedBox(width: 6),
                Text(
                  'Additional Certificate Details',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: navy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...fields,
          ],
        ),
      ),
    ];
  }

  void _newRequestDialog() {
    final nameCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final purposeCtrl = TextEditingController();

    // Certificate-specific controllers
    final businessNameCtrl = TextEditingController();
    final businessNatureCtrl = TextEditingController();
    final ctcNoCtrl = TextEditingController();
    final ctcIssuedOnCtrl = TextEditingController();
    final ageCtrl = TextEditingController();
    final occupationCtrl = TextEditingController();
    final incomeCtrl = TextEditingController();
    final residencySinceCtrl = TextEditingController(text: '2021');
    final yearsResidingCtrl = TextEditingController();
    final dobCtrl = TextEditingController();
    final pobCtrl = TextEditingController();
    final genderCtrl = TextEditingController();
    final relationshipCtrl = TextEditingController();
    final repNameCtrl = TextEditingController();
    final minorNameCtrl = TextEditingController();
    final minorAgeCtrl = TextEditingController();
    final partnerNameCtrl = TextEditingController();
    final cohabSinceCtrl = TextEditingController();

    bool isRegisteredResident = _residents.isNotEmpty;
    dynamic selectedResident;
    String selectedCert = _certificates.isNotEmpty
        ? (_certificates.first['name'] ?? 'Barangay Clearance').toString()
        : 'Barangay Clearance';
    bool saving = false;

    void applyResidentProfile(dynamic res) {
      if (res == null) return;
      nameCtrl.text = (res['full_name'] ?? '').toString();
      addressCtrl.text = (res['address'] ?? '').toString();
      final rawDob = res['birthdate']?.toString();
      if (rawDob != null && rawDob.isNotEmpty) {
        dobCtrl.text = _fmtLongDate(rawDob);
        final computedAge = _computeAge(rawDob);
        if (computedAge != null) ageCtrl.text = '$computedAge';
      }
    }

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

          final activeKind = CertificatePdfService.resolveKind(selectedCert);
          final showPurpose =
              activeKind != CertificateTemplateKind.businessPermit &&
                  activeKind != CertificateTemplateKind.firstTimeJobSeeker &&
                  activeKind != CertificateTemplateKind.attestation &&
                  activeKind != CertificateTemplateKind.centenarianHealth;

          return AlertDialog(
            title: const Text('New Document Request'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment<bool>(
                          value: true,
                          icon: Icon(Icons.person_search, size: 16),
                          label: Text('Registered Resident'),
                        ),
                        ButtonSegment<bool>(
                          value: false,
                          icon: Icon(Icons.edit_note, size: 16),
                          label: Text('Unlisted / Manual'),
                        ),
                      ],
                      selected: {isRegisteredResident},
                      onSelectionChanged: (selection) {
                        setDialogState(() {
                          isRegisteredResident = selection.first;
                          if (!isRegisteredResident) {
                            selectedResident = null;
                            nameCtrl.clear();
                            addressCtrl.clear();
                            dobCtrl.clear();
                            ageCtrl.clear();
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    if (isRegisteredResident) ...[
                      DropdownButtonFormField<dynamic>(
                        initialValue: selectedResident,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Select Resident *',
                        ),
                        items: _residents
                            .map(
                              (res) => DropdownMenuItem<dynamic>(
                                value: res,
                                child: Text(
                                  '${res['full_name']} (${res['is_voter'] == true ? 'Voter' : 'Non-Voter'})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          setDialogState(() {
                            selectedResident = val;
                            applyResidentProfile(val);
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Address (Auto-filled from Profile) *',
                        ),
                      ),
                    ] else ...[
                      TextField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Full Name *',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: addressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Complete Address *',
                        ),
                      ),
                    ],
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
                    if (showPurpose) ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: purposeCtrl,
                        decoration: InputDecoration(
                          labelText: activeKind ==
                                  CertificateTemplateKind.comelec
                              ? 'Purpose (e.g., COMELEC REGISTRATION)'
                              : 'Purpose (e.g., Employment, Scholarship, ID)',
                        ),
                      ),
                    ],
                    ..._buildDynamicFields(
                      kind: activeKind,
                      businessNameCtrl: businessNameCtrl,
                      businessNatureCtrl: businessNatureCtrl,
                      ctcNoCtrl: ctcNoCtrl,
                      ctcIssuedOnCtrl: ctcIssuedOnCtrl,
                      ageCtrl: ageCtrl,
                      occupationCtrl: occupationCtrl,
                      incomeCtrl: incomeCtrl,
                      residencySinceCtrl: residencySinceCtrl,
                      yearsResidingCtrl: yearsResidingCtrl,
                      dobCtrl: dobCtrl,
                      pobCtrl: pobCtrl,
                      genderCtrl: genderCtrl,
                      relationshipCtrl: relationshipCtrl,
                      repNameCtrl: repNameCtrl,
                      minorNameCtrl: minorNameCtrl,
                      minorAgeCtrl: minorAgeCtrl,
                      partnerNameCtrl: partnerNameCtrl,
                      cohabSinceCtrl: cohabSinceCtrl,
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
                        if (isRegisteredResident && selectedResident == null) {
                          _toast('Please select a resident from the list.',
                              isError: true);
                          return;
                        }
                        if (nameCtrl.text.trim().isEmpty ||
                            addressCtrl.text.trim().isEmpty) {
                          _toast('Please enter the full name and address.',
                              isError: true);
                          return;
                        }
                        setDialogState(() => saving = true);

                        dynamic linkedResident = selectedResident;
                        if (!isRegisteredResident) {
                          final typed = nameCtrl.text.trim().toLowerCase();
                          for (final res in _residents) {
                            if ((res['full_name'] ?? '')
                                    .toString()
                                    .trim()
                                    .toLowerCase() ==
                                typed) {
                              linkedResident = res;
                              break;
                            }
                          }
                        }

                        final details = <String, dynamic>{
                          if (businessNameCtrl.text.trim().isNotEmpty)
                            'business_name': businessNameCtrl.text.trim(),
                          if (businessNatureCtrl.text.trim().isNotEmpty)
                            'business_nature': businessNatureCtrl.text.trim(),
                          if (ctcNoCtrl.text.trim().isNotEmpty)
                            'ctc_number': ctcNoCtrl.text.trim(),
                          if (ctcIssuedOnCtrl.text.trim().isNotEmpty)
                            'ctc_issued_on': ctcIssuedOnCtrl.text.trim(),
                          if (ageCtrl.text.trim().isNotEmpty)
                            'age': ageCtrl.text.trim(),
                          if (occupationCtrl.text.trim().isNotEmpty)
                            'occupation': occupationCtrl.text.trim(),
                          if (incomeCtrl.text.trim().isNotEmpty)
                            'monthly_income': incomeCtrl.text.trim(),
                          if (residencySinceCtrl.text.trim().isNotEmpty)
                            'residency_since': residencySinceCtrl.text.trim(),
                          if (yearsResidingCtrl.text.trim().isNotEmpty)
                            'years_residing': yearsResidingCtrl.text.trim(),
                          if (dobCtrl.text.trim().isNotEmpty)
                            'birthdate': dobCtrl.text.trim(),
                          if (pobCtrl.text.trim().isNotEmpty)
                            'place_of_birth': pobCtrl.text.trim(),
                          if (genderCtrl.text.trim().isNotEmpty)
                            'gender': genderCtrl.text.trim(),
                          if (relationshipCtrl.text.trim().isNotEmpty)
                            'relationship': relationshipCtrl.text.trim(),
                          if (repNameCtrl.text.trim().isNotEmpty)
                            'representative_name': repNameCtrl.text.trim(),
                          if (minorNameCtrl.text.trim().isNotEmpty)
                            'minor_name': minorNameCtrl.text.trim(),
                          if (minorAgeCtrl.text.trim().isNotEmpty)
                            'minor_age': minorAgeCtrl.text.trim(),
                          if (partnerNameCtrl.text.trim().isNotEmpty)
                            'partner_name': partnerNameCtrl.text.trim(),
                          if (cohabSinceCtrl.text.trim().isNotEmpty)
                            'cohabitation_since': cohabSinceCtrl.text.trim(),
                        };

                        final due = DateTime.now().add(const Duration(days: 2));
                        final isoDue =
                            '${due.year}-${due.month.toString().padLeft(2, '0')}-${due.day.toString().padLeft(2, '0')}';

                        try {
                          await _db.from('document_requests').insert({
                            'resident_id': linkedResident?['id'],
                            'requester_name': linkedResident != null
                                ? (linkedResident['full_name'] ??
                                        nameCtrl.text.trim())
                                    .toString()
                                : nameCtrl.text.trim(),
                            'requester_address': addressCtrl.text.trim(),
                            'certificate_type': selectedCert,
                            'purpose': purposeCtrl.text.trim(),
                            'certificate_details': details,
                            'is_verified_resident': linkedResident != null,
                            'target_release_date': isoDue,
                            'status': linkedResident != null
                                ? 'Verified'
                                : 'Pending',
                          });
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          _toast('Document request recorded.');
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

    bool verifiedResident = req['is_verified_resident'] == true;
    dynamic linkedResidentId = req['resident_id'];
    final remarksCtrl =
        TextEditingController(text: (req['remarks'] ?? '').toString());
    bool saving = false;

    final autoMatch = _findLinkedResident(req);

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
                  if ((req['purpose'] ?? '').toString().trim().isNotEmpty)
                    Text('Purpose: ${req['purpose']}'),
                  Text(
                    '2-Day Target Release: ${_fmtDate(req['target_release_date']?.toString())}',
                  ),
                  const Divider(height: 20),
                  if (autoMatch != null &&
                      (!verifiedResident || linkedResidentId == null))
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
                              'Matched to ${autoMatch['full_name']} in Resident Profiling (${autoMatch['is_voter'] == true ? 'Voter' : 'Non-Voter'}).',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setDialogState(() {
                                linkedResidentId = autoMatch['id'];
                                verifiedResident = true;
                                if (status == 'Pending') status = 'Verified';
                              });
                            },
                            child: const Text('Link & Verify'),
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
            TextButton.icon(
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              label: const Text('Preview / Print'),
              onPressed: saving ? null : () => _openPrintPreview(req),
            ),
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
                        'resident_id': linkedResidentId,
                        'status': status,
                        'is_verified_resident': verifiedResident,
                        'remarks': remarksCtrl.text.trim(),
                      };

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