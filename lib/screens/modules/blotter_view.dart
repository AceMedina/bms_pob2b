import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/portal_widgets.dart';

class BlotterView extends StatefulWidget {
  const BlotterView({super.key});

  @override
  State<BlotterView> createState() => _BlotterViewState();
}

class _BlotterViewState extends State<BlotterView> {
  final _db = Supabase.instance.client;
  final _searchCtrl = TextEditingController();

  List<dynamic> _cases = [];
  List<dynamic> _residents = [];
  bool _loading = true;
  String _statusFilter = 'All';

  static const _statuses = [
    'All',
    'For Review',
    'Scheduled Mediation',
    'Settled / Amicably Resolved',
    'Issued Certificate to File Action',
    'Dismissed',
  ];

  static const _categories = [
    'Neighbor / Boundary Dispute',
    'Noise / Public Disturbance',
    'Physical Injury (Slight)',
    'Oral Defamation / Slander',
    'Unpaid Debt / Estafa (Small Claims)',
    'Property Damage',
    'Domestic / Family Dispute',
    'Lost & Found / Theft (Petty)',
    'Curfew / Ordinance Violation',
    'Other Community Incident',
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
            .from('blotter_cases')
            .select()
            .eq('is_archived', false)
            .order('created_at', ascending: false),
        _db
            .from('residents')
            .select('id, full_name, address, mobile_number')
            .eq('is_archived', false)
            .order('full_name', ascending: true),
      ]);

      if (!mounted) return;
      setState(() {
        _cases = results[0] as List;
        _residents = results[1] as List;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast('Failed to load blotter cases: $e', isError: true);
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

  String _fmtDateYmd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmtDate(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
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

  Color _statusColor(String status) {
    switch (status) {
      case 'Scheduled Mediation':
        return Colors.blue.shade700;
      case 'Settled / Amicably Resolved':
        return green;
      case 'Issued Certificate to File Action':
        return Colors.deepPurple.shade700;
      case 'Dismissed':
        return Colors.grey.shade700;
      default:
        return Colors.orange.shade800;
    }
  }

  Future<void> _archiveCase(dynamic item) async {
    try {
      await _db
          .from('blotter_cases')
          .update({'is_archived': true})
          .eq('id', item['id']);
      _toast('Blotter case moved to archive.');
      _loadAll();
    } catch (e) {
      _toast('Could not archive case: $e', isError: true);
    }
  }

  Widget _datePickerBox({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
    VoidCallback? onClear,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: standardDropdownDecoration(label).copyWith(
          suffixIcon: value != null && onClear != null
              ? IconButton(
                  tooltip: 'Clear date',
                  icon: const Icon(Icons.close, size: 17),
                  onPressed: onClear,
                )
              : const Icon(Icons.calendar_today_outlined, size: 17),
        ),
        child: Text(
          value == null ? 'YYYY-MM-DD' : _fmtDateYmd(value),
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13.5,
            color: value == null ? const Color(0xFF6B7280) : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _sectionHeading(String text) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            color: navy,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = _cases.where((c) {
      final status = (c['status'] ?? 'For Review').toString();
      if (_statusFilter != 'All' && status != _statusFilter) return false;
      if (q.isEmpty) return true;
      final blt = (c['blotter_number'] ?? '').toString().toLowerCase();
      final comp = (c['complainant_name'] ?? '').toString().toLowerCase();
      final resp = (c['respondent_name'] ?? '').toString().toLowerCase();
      final cat = (c['case_category'] ?? '').toString().toLowerCase();
      return blt.contains(q) ||
          comp.contains(q) ||
          resp.contains(q) ||
          cat.contains(q);
    }).toList();

    return ModuleScaffold(
      title: 'Blotter & Cases',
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
                    prefixIcon: const Icon(Icons.search, size: 18),
                    hintText: 'Search blotter #, parties, case...',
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
                label: '+ File Blotter Case',
                onPressed: _addCaseDialog,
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
                    'BLOTTER #',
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
                    'PARTIES INVOLVED',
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
                    'CLASSIFICATION',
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
                    'MEDIATION',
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
                          'No blotter cases found.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadAll,
                        child: ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (context, i) {
                            final c = filtered[i];
                            final bltNum =
                                (c['blotter_number'] ?? '—').toString();
                            final comp =
                                (c['complainant_name'] ?? '').toString();
                            final resp =
                                (c['respondent_name'] ?? '').toString();
                            final cat =
                                (c['case_category'] ?? 'Community Incident')
                                    .toString();
                            final medDate = _fmtDate(
                              c['mediation_date']?.toString(),
                            );
                            final status =
                                (c['status'] ?? 'For Review').toString();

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
                                        horizontal: 4,
                                      ),
                                      child: Text(
                                        bltNum,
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
                                        horizontal: 6,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Text(
                                            comp,
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            resp.isEmpty
                                                ? 'vs. Unspecified'
                                                : 'vs. $resp',
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: Colors.black54,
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
                                        horizontal: 6,
                                      ),
                                      child: Text(
                                        cat,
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
                                        horizontal: 4,
                                      ),
                                      child: Text(
                                        medDate,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 3,
                                    child: Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 3,
                                        ),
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
                                            fontSize: 10.5,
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
                                              onPressed: () => _manageDialog(c),
                                              style: TextButton.styleFrom(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                ),
                                                minimumSize: Size.zero,
                                              ),
                                              child: const Text(
                                                'Manage',
                                                style: TextStyle(fontSize: 12),
                                              ),
                                            ),
                                            const Text(
                                              '|',
                                              style: TextStyle(
                                                color: Colors.black26,
                                              ),
                                            ),
                                            TextButton(
                                              onPressed: () => _archiveCase(c),
                                              style: TextButton.styleFrom(
                                                foregroundColor:
                                                    Colors.red.shade700,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 6,
                                                ),
                                                minimumSize: Size.zero,
                                              ),
                                              child: const Text(
                                                'Archive',
                                                style: TextStyle(fontSize: 12),
                                              ),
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

  void _addCaseDialog() {
    final compNameCtrl = TextEditingController();
    final compAddrCtrl = TextEditingController();
    final compContactCtrl = TextEditingController();
    final respNameCtrl = TextEditingController();
    final respAddrCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    final narrativeCtrl = TextEditingController();

    dynamic selectedComplainant;
    dynamic selectedRespondent;
    String category = _categories.first;
    DateTime incidentDate = DateTime.now();
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => StandardFormDialog(
          title: 'File New Blotter Case',
          maxWidth: 540,
          saveLabel: 'File Case',
          saving: saving,
          helperText:
              'All filed cases start with "For Review" status until scheduled for Lupon mediation.',
          fields: [
            DropdownButtonFormField<String>(
              initialValue: category,
              isExpanded: true,
              decoration: standardDropdownDecoration(
                'Katarungang Pambarangay Classification *',
              ),
              items: _categories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setDialogState(() => category = v);
              },
            ),
            _sectionHeading('Complainant Details'),
            if (_residents.isNotEmpty)
              DropdownButtonFormField<dynamic>(
                initialValue: selectedComplainant,
                isExpanded: true,
                decoration: standardDropdownDecoration(
                  'Auto-fill from Resident Profiling (Optional)',
                ),
                items: [
                  const DropdownMenuItem<dynamic>(
                    value: null,
                    child: Text('— Manual Entry —'),
                  ),
                  ..._residents.map(
                    (res) => DropdownMenuItem<dynamic>(
                      value: res,
                      child: Text(
                        (res['full_name'] ?? '').toString(),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (val) {
                  setDialogState(() {
                    selectedComplainant = val;
                    if (val != null) {
                      compNameCtrl.text = (val['full_name'] ?? '').toString();
                      compAddrCtrl.text = (val['address'] ?? '').toString();
                      compContactCtrl.text =
                          (val['mobile_number'] ?? '').toString();
                    }
                  });
                },
              ),
            TextField(
              controller: compNameCtrl,
              decoration: standardInputDecoration(
                labelText: 'Complainant Full Name *',
              ),
            ),
            FormTwoCol(
              left: TextField(
                controller: compAddrCtrl,
                decoration: standardInputDecoration(
                  labelText: 'Complainant Address',
                ),
              ),
              right: TextField(
                controller: compContactCtrl,
                decoration: standardInputDecoration(
                  labelText: 'Mobile / Contact #',
                ),
              ),
            ),
            _sectionHeading('Respondent Details'),
            if (_residents.isNotEmpty)
              DropdownButtonFormField<dynamic>(
                initialValue: selectedRespondent,
                isExpanded: true,
                decoration: standardDropdownDecoration(
                  'Auto-fill Respondent (Optional)',
                ),
                items: [
                  const DropdownMenuItem<dynamic>(
                    value: null,
                    child: Text('— Manual Entry —'),
                  ),
                  ..._residents.map(
                    (res) => DropdownMenuItem<dynamic>(
                      value: res,
                      child: Text(
                        (res['full_name'] ?? '').toString(),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (val) {
                  setDialogState(() {
                    selectedRespondent = val;
                    if (val != null) {
                      respNameCtrl.text = (val['full_name'] ?? '').toString();
                      respAddrCtrl.text = (val['address'] ?? '').toString();
                    }
                  });
                },
              ),
            FormTwoCol(
              left: TextField(
                controller: respNameCtrl,
                decoration: standardInputDecoration(
                  labelText: 'Respondent Name *',
                ),
              ),
              right: TextField(
                controller: respAddrCtrl,
                decoration: standardInputDecoration(
                  labelText: 'Respondent Address',
                ),
              ),
            ),
            _sectionHeading('Incident Details'),
            FormTwoCol(
              left: _datePickerBox(
                label: 'Incident Date',
                value: incidentDate,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: incidentDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setDialogState(() => incidentDate = picked);
                  }
                },
              ),
              right: TextField(
                controller: locationCtrl,
                decoration: standardInputDecoration(
                  labelText: 'Incident Location',
                ),
              ),
            ),
            TextField(
              controller: narrativeCtrl,
              maxLines: 3,
              decoration: standardInputDecoration(
                labelText: 'Incident Narrative / Complaint Summary *',
              ),
            ),
          ],
          onSave: () async {
            if (compNameCtrl.text.trim().isEmpty ||
                narrativeCtrl.text.trim().isEmpty) {
              _toast(
                'Please enter the complainant name and narrative.',
                isError: true,
              );
              return;
            }
            setDialogState(() => saving = true);

            final isoIncident = _fmtDateYmd(incidentDate);

            try {
              await _db.from('blotter_cases').insert({
                'complainant_name': compNameCtrl.text.trim(),
                'complainant_address': compAddrCtrl.text.trim(),
                'complainant_contact': compContactCtrl.text.trim(),
                'respondent_name': respNameCtrl.text.trim(),
                'respondent_address': respAddrCtrl.text.trim(),
                'case_category': category,
                'incident_date': isoIncident,
                'incident_location': locationCtrl.text.trim(),
                'narrative': narrativeCtrl.text.trim(),
                'status': 'For Review',
              });
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              _toast('Blotter case filed.');
              _loadAll();
            } catch (e) {
              setDialogState(() => saving = false);
              _toast('Failed to file blotter: $e', isError: true);
            }
          },
        ),
      ),
    );
  }

  void _manageDialog(dynamic item) {
    String status = (item['status'] ?? 'For Review').toString();
    if (!_statuses.contains(status) || status == 'All') status = 'For Review';

    DateTime? mediationDate = item['mediation_date'] != null
        ? DateTime.tryParse(item['mediation_date'].toString())
        : null;
    final luponCtrl = TextEditingController(
      text: (item['lupon_assigned'] ?? '').toString(),
    );
    final resolutionCtrl = TextEditingController(
      text: (item['resolution_notes'] ?? '').toString(),
    );
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => StandardFormDialog(
          title: 'Manage Blotter · ${item['blotter_number'] ?? ''}',
          maxWidth: 520,
          saveLabel: 'Save Changes',
          saving: saving,
          fields: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Complainant: ${item['complainant_name'] ?? ''} (${item['complainant_contact'] ?? 'No contact'})',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: navy),
                  ),
                  const SizedBox(height: 4),
                  Text('Respondent: ${item['respondent_name'] ?? '—'}',
                      style: const TextStyle(fontSize: 13)),
                  Text('Category: ${item['case_category'] ?? ''}',
                      style: const TextStyle(fontSize: 13)),
                  Text(
                    'Incident: ${_fmtDate(item['incident_date']?.toString())} at ${item['incident_location'] ?? '—'}',
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: panel,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      (item['narrative'] ?? 'No narrative provided.')
                          .toString(),
                      style: const TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            FormTwoCol(
              left: DropdownButtonFormField<String>(
                initialValue: status,
                isExpanded: true,
                decoration: standardDropdownDecoration('Case Status'),
                items: _statuses
                    .where((s) => s != 'All')
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => status = v);
                },
              ),
              right: _datePickerBox(
                label: 'Lupon Mediation Date',
                value: mediationDate,
                onClear: () => setDialogState(() => mediationDate = null),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: mediationDate ?? DateTime.now(),
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) {
                    setDialogState(() {
                      mediationDate = picked;
                      if (status == 'For Review') {
                        status = 'Scheduled Mediation';
                      }
                    });
                  }
                },
              ),
            ),
            TextField(
              controller: luponCtrl,
              decoration: standardInputDecoration(
                labelText: 'Assigned Lupon / Barangay Official',
              ),
            ),
            TextField(
              controller: resolutionCtrl,
              maxLines: 3,
              decoration: standardInputDecoration(
                labelText: 'Mediation Minutes / Amicable Settlement Notes',
              ),
            ),
          ],
          onSave: () async {
            setDialogState(() => saving = true);
            final isoMed =
                mediationDate == null ? null : _fmtDateYmd(mediationDate!);

            try {
              await _db
                  .from('blotter_cases')
                  .update({
                    'status': status,
                    'mediation_date': isoMed,
                    'lupon_assigned': luponCtrl.text.trim(),
                    'resolution_notes': resolutionCtrl.text.trim(),
                  })
                  .eq('id', item['id']);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              _toast('Blotter case updated.');
              _loadAll();
            } catch (e) {
              setDialogState(() => saving = false);
              _toast('Update failed: $e', isError: true);
            }
          },
        ),
      ),
    );
  }
}