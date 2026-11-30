import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../widgets/portal_widgets.dart';

class ResidentsView extends StatefulWidget {
  const ResidentsView({super.key});

  @override
  State<ResidentsView> createState() => _ResidentsViewState();
}

class _ResidentsViewState extends State<ResidentsView> {
  final _db = Supabase.instance.client;
  final search = TextEditingController();

  List<dynamic> _residents = [];
  bool _loading = true;
  String category = 'All Categories';

  static const _categories = [
    'All Categories',
    'Registered Voter',
    'Senior Citizen',
    'PWD',
    'Solo Parent',
    '4Ps',
    'Indigent',
    'Informal Settler',
    'Household Head',
  ];

  static const _civilStatuses = ['Single', 'Married', 'Widowed', 'Separated'];
  static const _genders = ['Male', 'Female'];
  static const _schoolingOptions = [
    'Not Applicable',
    'In School',
    'Out of School Youth (OSY)',
    'Graduated',
  ];

  @override
  void initState() {
    super.initState();
    _loadResidents();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _loadResidents() async {
    setState(() => _loading = true);
    try {
      final rows = await _db
          .from('residents')
          .select()
          .eq('is_archived', false)
          .order('full_name', ascending: true);
      if (!mounted) return;
      setState(() {
        _residents = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast('Failed to load residents: $e', isError: true);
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

  bool _matchesCategory(dynamic r) {
    switch (category) {
      case 'Registered Voter':
        return r['is_voter'] == true;
      case 'Senior Citizen':
        return r['is_senior'] == true;
      case 'PWD':
        return r['is_pwd'] == true;
      case 'Solo Parent':
        return r['is_solo_parent'] == true;
      case '4Ps':
        return r['is_4ps'] == true;
      case 'Indigent':
        return r['is_indigent'] == true;
      case 'Informal Settler':
        return r['is_informal_settler'] == true;
      case 'Household Head':
        return r['is_household_head'] == true;
      default:
        return true;
    }
  }

  String _sectorSummary(dynamic r) {
    final tags = <String>[];
    if (r['is_household_head'] == true) tags.add('Head');
    if (r['is_voter'] == true) tags.add('Voter');
    if (r['is_senior'] == true) tags.add('Senior');
    if (r['is_pwd'] == true) tags.add('PWD');
    if (r['is_solo_parent'] == true) tags.add('Solo Parent');
    if (r['is_4ps'] == true) tags.add('4Ps');
    if (r['is_indigent'] == true) tags.add('Indigent');
    if (r['is_informal_settler'] == true) tags.add('Informal Settler');
    return tags.isEmpty ? 'General Resident' : tags.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.trim().toLowerCase();
    final filtered = _residents.where((r) {
      if (!_matchesCategory(r)) return false;
      if (q.isEmpty) return true;
      final name = (r['full_name'] ?? '').toString().toLowerCase();
      final addr = (r['address'] ?? '').toString().toLowerCase();
      final hh = (r['household_number'] ?? '').toString().toLowerCase();
      return name.contains(q) || addr.contains(q) || hh.contains(q);
    }).toList();

    return ModuleScaffold(
      title: 'Residents List',
      child: Column(
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 240,
                height: 40,
                child: TextField(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, size: 18),
                    hintText: 'Search name, address, HH#',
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
              SizedBox(
                height: 40,
                child: OutlinedButton.icon(
                  onPressed: () => setState(() {
                    search.clear();
                    category = 'All Categories';
                  }),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: navy,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.filter_alt_off_outlined, size: 17),
                  label: const Text('Reset', style: TextStyle(fontSize: 12.5)),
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
                    value: category,
                    style: const TextStyle(fontSize: 12.5, color: navy),
                    icon: const Icon(Icons.keyboard_arrow_down, size: 18),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => category = v);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              PrimaryPillButton(
                label: '+ Add Resident',
                onPressed: () => _openFormDialog(),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const TableHeader(
            ['NO.', 'NAME', 'HH # / ADDRESS', 'CLASSIFICATION', 'ACTION'],
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No resident records found.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      )
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, i) {
                          final r = filtered[i];
                          final hh = (r['household_number'] ?? '').toString();
                          final addr = (r['address'] ?? '').toString();
                          final hhAddr = [
                            if (hh.isNotEmpty) 'HH#$hh',
                            if (addr.isNotEmpty) addr,
                          ].join(' · ');

                          return Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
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
                                  child: Text('${i + 1}',
                                      style: const TextStyle(fontSize: 13)),
                                ),
                                Expanded(
                                  child: Text(
                                    (r['full_name'] ?? '').toString(),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    hhAddr.isEmpty ? '—' : hhAddr,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    _sectorSummary(r),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: navy,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Row(
                                    children: [
                                      TextButton(
                                        onPressed: () =>
                                            _openFormDialog(existing: r),
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6),
                                          minimumSize: Size.zero,
                                        ),
                                        child: const Text('Edit',
                                            style: TextStyle(fontSize: 12)),
                                      ),
                                      const Text('|',
                                          style:
                                              TextStyle(color: Colors.black26)),
                                      TextButton(
                                        onPressed: () => _archiveDialog(r),
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.red.shade700,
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
        ],
      ),
    );
  }

  // Add or update resident profiling modal
  void _openFormDialog({dynamic existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(
        text: isEdit ? (existing['full_name'] ?? '').toString() : '');
    final addressCtrl = TextEditingController(
        text: isEdit ? (existing['address'] ?? '').toString() : '');
    final purokCtrl = TextEditingController(
        text: isEdit ? (existing['purok'] ?? '').toString() : '');
    final hhCtrl = TextEditingController(
        text: isEdit ? (existing['household_number'] ?? '').toString() : '');
    final familyCountCtrl = TextEditingController(
        text: isEdit ? '${existing['family_member_count'] ?? 1}' : '1');
    final birthplaceCtrl = TextEditingController(
        text: isEdit ? (existing['birthplace'] ?? '').toString() : '');
    final contactCtrl = TextEditingController(
        text: isEdit ? (existing['contact_number'] ?? '').toString() : '');
    final incomeCtrl = TextEditingController(
        text: isEdit && existing['monthly_income'] != null
            ? '${existing['monthly_income']}'
            : '');
    final medsCtrl = TextEditingController(
        text: isEdit ? (existing['maintenance_meds'] ?? '').toString() : '');
    final disabilityCtrl = TextEditingController(
        text: isEdit ? (existing['disability_details'] ?? '').toString() : '');

    DateTime? birthday = isEdit && existing['birthday'] != null
        ? DateTime.tryParse(existing['birthday'].toString())
        : null;
    String civilStatus = isEdit
        ? (existing['civil_status'] ?? 'Single').toString()
        : 'Single';
    String gender =
        isEdit ? (existing['gender'] ?? 'Male').toString() : 'Male';
    String schooling = isEdit
        ? (existing['children_schooling'] ?? 'Not Applicable').toString()
        : 'Not Applicable';

    bool isHead = isEdit ? (existing['is_household_head'] == true) : false;
    bool isVoter = isEdit ? (existing['is_voter'] == true) : false;
    bool isSenior = isEdit ? (existing['is_senior'] == true) : false;
    bool isPwd = isEdit ? (existing['is_pwd'] == true) : false;
    bool isSoloParent = isEdit ? (existing['is_solo_parent'] == true) : false;
    bool is4ps = isEdit ? (existing['is_4ps'] == true) : false;
    bool isIndigent = isEdit ? (existing['is_indigent'] == true) : false;
    bool isInformal =
        isEdit ? (existing['is_informal_settler'] == true) : false;

    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Update Resident Profile' : 'Add New Resident'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Personal Information',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, color: navy)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Full Name (Last, First Middle) *',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _genders.contains(gender)
                              ? gender
                              : _genders.first,
                          decoration: const InputDecoration(labelText: 'Sex'),
                          items: _genders
                              .map((g) =>
                                  DropdownMenuItem(value: g, child: Text(g)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setDialogState(() => gender = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _civilStatuses.contains(civilStatus)
                              ? civilStatus
                              : _civilStatuses.first,
                          decoration:
                              const InputDecoration(labelText: 'Civil Status'),
                          items: _civilStatuses
                              .map((s) =>
                                  DropdownMenuItem(value: s, child: Text(s)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setDialogState(() => civilStatus = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.cake_outlined, size: 16),
                          label: Text(
                            birthday == null
                                ? 'Select Birthday'
                                : 'Bday: ${birthday!.year}-${birthday!.month.toString().padLeft(2, '0')}-${birthday!.day.toString().padLeft(2, '0')}',
                          ),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: birthday ?? DateTime(1995, 1, 1),
                              firstDate: DateTime(1900),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              final now = DateTime.now();
                              int age = now.year - picked.year;
                              if (now.month < picked.month ||
                                  (now.month == picked.month &&
                                      now.day < picked.day)) {
                                age--;
                              }
                              setDialogState(() {
                                birthday = picked;
                                if (age >= 60) isSenior = true;
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: birthplaceCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Birthplace'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: contactCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Contact Number'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: incomeCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Monthly Income (Optional)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Address & Household Info',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, color: navy)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: addressCtrl,
                          decoration: const InputDecoration(
                              labelText: 'House No. & Street *'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: purokCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Purok / Sitio'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hhCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Household Number'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: familyCountCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Family Members'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _schoolingOptions.contains(schooling)
                        ? schooling
                        : _schoolingOptions.first,
                    decoration: const InputDecoration(
                        labelText: 'Children Schooling Status'),
                    items: _schoolingOptions
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => schooling = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text('Classifications & Sector Tags',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, color: navy)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      FilterChip(
                        label: const Text('Household Head'),
                        selected: isHead,
                        onSelected: (v) => setDialogState(() => isHead = v),
                      ),
                      FilterChip(
                        label: const Text('Registered Voter'),
                        selected: isVoter,
                        onSelected: (v) => setDialogState(() => isVoter = v),
                      ),
                      FilterChip(
                        label: const Text('Senior Citizen'),
                        selected: isSenior,
                        onSelected: (v) => setDialogState(() => isSenior = v),
                      ),
                      FilterChip(
                        label: const Text('PWD'),
                        selected: isPwd,
                        onSelected: (v) => setDialogState(() => isPwd = v),
                      ),
                      FilterChip(
                        label: const Text('Solo Parent'),
                        selected: isSoloParent,
                        onSelected: (v) =>
                            setDialogState(() => isSoloParent = v),
                      ),
                      FilterChip(
                        label: const Text('4Ps'),
                        selected: is4ps,
                        onSelected: (v) => setDialogState(() => is4ps = v),
                      ),
                      FilterChip(
                        label: const Text('Indigent'),
                        selected: isIndigent,
                        onSelected: (v) =>
                            setDialogState(() => isIndigent = v),
                      ),
                      FilterChip(
                        label: const Text('Informal Settler'),
                        selected: isInformal,
                        onSelected: (v) =>
                            setDialogState(() => isInformal = v),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Health Notes',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, color: navy)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: medsCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Maintenance Meds (Optional)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: disabilityCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Disability Details (Optional)',
                          ),
                        ),
                      ),
                    ],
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
                      final fullName = nameCtrl.text.trim();
                      if (fullName.isEmpty) return;
                      setDialogState(() => saving = true);

                      final isoBday = birthday == null
                          ? null
                          : '${birthday!.year}-${birthday!.month.toString().padLeft(2, '0')}-${birthday!.day.toString().padLeft(2, '0')}';

                      final payload = {
                        'full_name': fullName,
                        'address': addressCtrl.text.trim(),
                        'purok': purokCtrl.text.trim(),
                        'household_number': hhCtrl.text.trim(),
                        'is_household_head': isHead,
                        'family_member_count':
                            int.tryParse(familyCountCtrl.text.trim()) ?? 1,
                        'children_schooling': schooling,
                        'birthday': isoBday,
                        'birthplace': birthplaceCtrl.text.trim(),
                        'civil_status': civilStatus,
                        'gender': gender,
                        'contact_number': contactCtrl.text.trim(),
                        'monthly_income':
                            double.tryParse(incomeCtrl.text.trim()),
                        'maintenance_meds': medsCtrl.text.trim(),
                        'disability_details': disabilityCtrl.text.trim(),
                        'is_voter': isVoter,
                        'is_senior': isSenior,
                        'is_pwd': isPwd,
                        'is_solo_parent': isSoloParent,
                        'is_4ps': is4ps,
                        'is_indigent': isIndigent,
                        'is_informal_settler': isInformal,
                      };

                      try {
                        if (isEdit) {
                          await _db
                              .from('residents')
                              .update(payload)
                              .eq('id', existing['id']);
                        } else {
                          await _db.from('residents').insert(payload);
                        }
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        _toast(isEdit
                            ? 'Resident profile updated.'
                            : 'Resident added!');
                        _loadResidents();
                      } catch (e) {
                        setDialogState(() => saving = false);
                        _toast('Error saving resident: $e', isError: true);
                      }
                    },
              child: Text(saving ? 'Saving...' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  // Archive resident with status reason (Moved Out / Deceased)
  void _archiveDialog(dynamic resident) {
    String status = 'Moved Out';
    final causeCtrl = TextEditingController();
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Archive ${resident['full_name']}'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration:
                      const InputDecoration(labelText: 'Archive Reason'),
                  items: const [
                    DropdownMenuItem(
                        value: 'Moved Out', child: Text('Moved Out / Relocated')),
                    DropdownMenuItem(value: 'Deceased', child: Text('Deceased')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => status = v);
                  },
                ),
                if (status == 'Deceased') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: causeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Cause of Death (Optional)',
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style:
                  FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: saving
                  ? null
                  : () async {
                      setDialogState(() => saving = true);
                      try {
                        await _db.from('residents').update({
                          'record_status': status,
                          'cause_of_death':
                              status == 'Deceased' ? causeCtrl.text.trim() : '',
                          'is_archived': true,
                        }).eq('id', resident['id']);
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        _toast('Resident moved to archive.');
                        _loadResidents();
                      } catch (e) {
                        setDialogState(() => saving = false);
                        _toast('Archive failed: $e', isError: true);
                      }
                    },
              child: Text(saving ? 'Archiving...' : 'Confirm Archive'),
            ),
          ],
        ),
      ),
    );
  }
}