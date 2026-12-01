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

  // Standard filters (default: 'All')
  String _typeFilter = 'All';
  String _sexFilter = 'All';
  String _civilStatusFilter = 'All';
  String _voterFilter = 'All';

  static const _residentTypes = [
    'Non-migrant',
    'Migrant',
    'Transient',
  ];

  static const _extensionNames = [
    '',
    'Jr.',
    'Sr.',
    'II',
    'III',
    'IV',
    'V',
  ];

  static const _sexes = [
    'Male',
    'Female',
  ];

  static const _genders = [
    'Man',
    'Woman',
    'LGBTQIA+',
    'Prefer not to say',
    'Others',
  ];

  static const _civilStatuses = [
    'Single',
    'Married',
    'Widowed',
    'Separated',
    'Annulled',
    'Live-in / Common Law',
  ];

  static const _bloodTypes = [
    '',
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
    'Unknown',
  ];

  static const _citizenships = [
    'Filipino',
    'Dual Citizen',
    'Foreign National',
  ];

  static const _ethnicities = [
    'Not Applicable (Non-IP)',
    'Aeta',
    'Dumagat',
    'Mangyan',
    'Igorot',
    'Lumad',
    'Badjao',
    'Others',
  ];

  static const _religions = [
    'Roman Catholic',
    'Iglesia ni Cristo',
    'Evangelical / Born Again',
    'Islam',
    'Aglipayan (Philippine Independent Church)',
    'Seventh-day Adventist',
    'Baptist',
    'Methodist',
    "Jehovah's Witnesses",
    'United Church of Christ in the Philippines (UCCP)',
    'Church of Jesus Christ of Latter-day Saints',
    'Buddhism',
    'None / No Religion',
    'Others',
  ];

  static const _educationLevels = [
    '',
    'Elementary Graduate',
    'High School Graduate',
    'Senior High School',
    'College Level',
    'College Graduate',
    'Vocational / Tech-Voc',
    'Elementary Level',
    'High School Level',
    'Postgraduate',
    'No Formal Education',
  ];

  int get _activeFilterCount {
    int count = 0;
    if (_typeFilter != 'All') count++;
    if (_sexFilter != 'All') count++;
    if (_civilStatusFilter != 'All') count++;
    if (_voterFilter != 'All') count++;
    return count;
  }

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

  String _fmtDateYmd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmtDisplayDate(dynamic raw) {
    if (raw == null) return '—';
    final d = DateTime.tryParse(raw.toString());
    if (d == null) return raw.toString();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  void _openFilterDialog() {
    String tempType = _typeFilter;
    String tempSex = _sexFilter;
    String tempCivil = _civilStatusFilter;
    String tempVoter = _voterFilter;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Filter Residents'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: tempType,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Type of Resident'),
                  items: ['All', ..._residentTypes]
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => tempType = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: tempSex,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Sex'),
                  items: ['All', ..._sexes]
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => tempSex = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: tempCivil,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Civil Status'),
                  items: ['All', ..._civilStatuses]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => tempCivil = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: tempVoter,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Voter Status'),
                  items: const [
                    DropdownMenuItem(value: 'All', child: Text('All')),
                    DropdownMenuItem(
                        value: 'Registered Voter',
                        child: Text('Registered Voter')),
                    DropdownMenuItem(
                        value: 'Resident Voter', child: Text('Resident Voter')),
                    DropdownMenuItem(
                        value: 'Non-Voter', child: Text('Non-Voter')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => tempVoter = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setDialogState(() {
                  tempType = 'All';
                  tempSex = 'All';
                  tempCivil = 'All';
                  tempVoter = 'All';
                });
              },
              child: const Text('Clear All'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                setState(() {
                  _typeFilter = tempType;
                  _sexFilter = tempSex;
                  _civilStatusFilter = tempCivil;
                  _voterFilter = tempVoter;
                });
                Navigator.pop(ctx);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.trim().toLowerCase();
    final filtered = _residents.where((r) {
      if (_typeFilter != 'All' &&
          (r['resident_type'] ?? '').toString() != _typeFilter) {
        return false;
      }
      if (_sexFilter != 'All' &&
          (r['sex'] ?? '').toString() != _sexFilter) {
        return false;
      }
      if (_civilStatusFilter != 'All' &&
          (r['civil_status'] ?? '').toString() != _civilStatusFilter) {
        return false;
      }
      if (_voterFilter == 'Registered Voter' && r['is_voter'] != true) {
        return false;
      }
      if (_voterFilter == 'Resident Voter' && r['is_resident_voter'] != true) {
        return false;
      }
      if (_voterFilter == 'Non-Voter' && r['is_voter'] == true) {
        return false;
      }
      if (q.isEmpty) return true;
      final name = (r['full_name'] ?? '').toString().toLowerCase();
      final code = (r['resident_code'] ?? '').toString().toLowerCase();
      final addr = (r['address'] ?? '').toString().toLowerCase();
      return name.contains(q) || code.contains(q) || addr.contains(q);
    }).toList();

    final filterCount = _activeFilterCount;

    return ModuleScaffold(
      title: 'Resident Profiling',
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 280,
                height: 40,
                child: TextField(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, size: 18),
                    hintText: 'Search name, code, address...',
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
              const SizedBox(width: 10),
              SizedBox(
                height: 40,
                child: OutlinedButton.icon(
                  onPressed: _openFilterDialog,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: navy,
                    backgroundColor: filterCount > 0
                        ? navy.withValues(alpha: 0.08)
                        : Colors.white,
                    side: BorderSide(
                      color: filterCount > 0 ? navy : line,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.filter_list, size: 18),
                  label: Text(
                    filterCount > 0 ? 'Filter ($filterCount)' : 'Filter',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (filterCount > 0 || search.text.isNotEmpty) ...[
                const SizedBox(width: 8),
                SizedBox(
                  height: 40,
                  child: TextButton.icon(
                    onPressed: () => setState(() {
                      search.clear();
                      _typeFilter = 'All';
                      _sexFilter = 'All';
                      _civilStatusFilter = 'All';
                      _voterFilter = 'All';
                    }),
                    icon: const Icon(Icons.close, size: 16),
                    label:
                        const Text('Reset', style: TextStyle(fontSize: 12.5)),
                  ),
                ),
              ],
              const Spacer(),
              PrimaryPillButton(
                label: '+ Add New',
                onPressed: () => _openFormDialog(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${filtered.length} ${filtered.length == 1 ? 'record' : 'records'}',
              style: const TextStyle(
                fontSize: 12.5,
                color: Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const TableHeader(
            ['NO.', 'RESIDENT', 'BIRTHDATE', 'CIVIL STATUS', 'SEX', 'STATUS', 'ACTION'],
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
                          final name = (r['full_name'] ?? '').toString();
                          final rType =
                              (r['resident_type'] ?? 'Non-migrant').toString();
                          final status = (r['status'] ?? 'Approved').toString();

                          return Container(
                            height: 54,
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
                                  flex: 2,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: navy,
                                        ),
                                      ),
                                      Text(
                                        rType,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    _fmtDisplayDate(r['birthdate']),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    (r['civil_status'] ?? '—').toString(),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    (r['sex'] ?? '—').toString(),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    status,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: status == 'Approved'
                                          ? green
                                          : Colors.orange.shade800,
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

  void _openFormDialog({dynamic existing}) {
    final isEdit = existing != null;

    // Section A: Inhabitant Information
    String residentType = isEdit
        ? (existing['resident_type'] ?? 'Non-migrant').toString()
        : 'Non-migrant';
    if (!_residentTypes.contains(residentType)) {
      residentType = 'Non-migrant';
    }
    DateTime? dateOfTransfer = isEdit && existing['date_of_transfer'] != null
        ? DateTime.tryParse(existing['date_of_transfer'].toString())
        : null;

    // Section B: Personal Information
    final firstNameCtrl = TextEditingController(
        text: isEdit ? (existing['first_name'] ?? '').toString() : '');
    final middleNameCtrl = TextEditingController(
        text: isEdit ? (existing['middle_name'] ?? '').toString() : '');
    final lastNameCtrl = TextEditingController(
        text: isEdit ? (existing['last_name'] ?? '').toString() : '');
    String extensionName =
        isEdit ? (existing['extension_name'] ?? '').toString() : '';
    if (!_extensionNames.contains(extensionName)) extensionName = '';

    DateTime? birthdate = isEdit && existing['birthdate'] != null
        ? DateTime.tryParse(existing['birthdate'].toString())
        : null;
    final birthplaceCtrl = TextEditingController(
        text: isEdit ? (existing['birthplace'] ?? '').toString() : '');
    final motherResCtrl = TextEditingController(
        text: isEdit
            ? (existing['residence_of_mother_upon_birth'] ?? '').toString()
            : '');

    String sex = isEdit ? (existing['sex'] ?? 'Male').toString() : 'Male';
    if (!_sexes.contains(sex)) sex = 'Male';

    final rawGender = isEdit ? (existing['gender'] ?? '').toString() : '';
    final isCustomGender = rawGender.isNotEmpty &&
        !_genders.contains(rawGender) &&
        rawGender != 'Others';
    String gender = isCustomGender
        ? 'Others'
        : (_genders.contains(rawGender) ? rawGender : 'Man');
    final genderOtherCtrl =
        TextEditingController(text: isCustomGender ? rawGender : '');

    String civilStatus = isEdit
        ? (existing['civil_status'] ?? 'Single').toString()
        : 'Single';
    if (!_civilStatuses.contains(civilStatus)) civilStatus = 'Single';

    // Section C: Contact Information & Mail Address (Purok excluded)
    final emailCtrl = TextEditingController(
        text: isEdit ? (existing['email'] ?? '').toString() : '');
    final mobileCtrl = TextEditingController(
        text: isEdit ? (existing['mobile_number'] ?? '').toString() : '');
    final telephoneCtrl = TextEditingController(
        text: isEdit ? (existing['telephone_number'] ?? '').toString() : '');
    final regionCtrl = TextEditingController(
        text: isEdit
            ? (existing['region'] ?? 'Region IV-A (CALABARZON)').toString()
            : 'Region IV-A (CALABARZON)');
    final provinceCtrl = TextEditingController(
        text: isEdit
            ? (existing['province'] ?? 'Cavite').toString()
            : 'Cavite');
    final cityMunCtrl = TextEditingController(
        text: isEdit
            ? (existing['city_municipality'] ?? 'City of Imus').toString()
            : 'City of Imus');
    final barangayCtrl = TextEditingController(
        text: isEdit
            ? (existing['barangay'] ?? 'Poblacion II-B').toString()
            : 'Poblacion II-B');
    final houseBlockLotCtrl = TextEditingController(
        text: isEdit ? (existing['house_block_lot'] ?? '').toString() : '');
    final streetCtrl = TextEditingController(
        text: isEdit ? (existing['street'] ?? '').toString() : '');
    final subdivisionCtrl = TextEditingController(
        text: isEdit ? (existing['subdivision'] ?? '').toString() : '');
    final zipCodeCtrl = TextEditingController(
        text: isEdit
            ? (existing['zip_code'] ?? '4103').toString()
            : '4103');

    // Section D: Identity Information
    String bloodType =
        isEdit ? (existing['blood_type'] ?? '').toString() : '';
    if (!_bloodTypes.contains(bloodType)) bloodType = '';

    final heightCtrl = TextEditingController(
        text: isEdit && existing['height_m'] != null
            ? '${existing['height_m']}'
            : '');
    final weightCtrl = TextEditingController(
        text: isEdit && existing['weight_kg'] != null
            ? '${existing['weight_kg']}'
            : '');

    String citizenship = isEdit
        ? (existing['citizenship'] ?? 'Filipino').toString()
        : 'Filipino';
    if (!_citizenships.contains(citizenship)) citizenship = 'Filipino';

    final complexionCtrl = TextEditingController(
        text: isEdit ? (existing['complexion'] ?? '').toString() : '');

    bool isVoter = isEdit ? (existing['is_voter'] == true) : false;
    bool isResidentVoter =
        isEdit ? (existing['is_resident_voter'] == true) : false;

    final lastVotedYearCtrl = TextEditingController(
        text: isEdit && existing['last_voted_year'] != null
            ? '${existing['last_voted_year']}'
            : '');

    final rawEthnicity = isEdit
        ? (existing['ethnicity'] ?? 'Not Applicable (Non-IP)').toString()
        : 'Not Applicable (Non-IP)';
    final isCustomEthnicity = rawEthnicity.isNotEmpty &&
        !_ethnicities.contains(rawEthnicity) &&
        rawEthnicity != 'Others';
    String ethnicity = isCustomEthnicity
        ? 'Others'
        : (_ethnicities.contains(rawEthnicity)
            ? rawEthnicity
            : 'Not Applicable (Non-IP)');
    final ethnicityOtherCtrl =
        TextEditingController(text: isCustomEthnicity ? rawEthnicity : '');

    final rawReligion = isEdit
        ? (existing['religion'] ?? 'Roman Catholic').toString()
        : 'Roman Catholic';
    final isCustomReligion = rawReligion.isNotEmpty &&
        !_religions.contains(rawReligion) &&
        rawReligion != 'Others';
    String religion = isCustomReligion
        ? 'Others'
        : (_religions.contains(rawReligion) ? rawReligion : 'Roman Catholic');
    final religionOtherCtrl =
        TextEditingController(text: isCustomReligion ? rawReligion : '');

    final occupationCtrl = TextEditingController(
        text: isEdit ? (existing['occupation'] ?? '').toString() : '');

    String education = isEdit
        ? (existing['educational_attainment'] ?? '').toString()
        : '';
    if (!_educationLevels.contains(education)) education = '';

    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title:
              Text(isEdit ? 'Edit Resident Record' : 'New Resident Record'),
          content: SizedBox(
            width: 720,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionBox(
                    title: 'Resident Information',
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: residentType,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Type of Resident *',
                              ),
                              items: _residentTypes
                                  .map((t) => DropdownMenuItem(
                                      value: t,
                                      child: Text(t,
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setDialogState(() => residentType = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.calendar_today, size: 16),
                              label: Text(
                                dateOfTransfer == null
                                    ? 'Date of Transfer (YYYY-MM-DD)'
                                    : 'Transfer: ${_fmtDateYmd(dateOfTransfer!)}',
                                overflow: TextOverflow.ellipsis,
                              ),
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: dateOfTransfer ?? DateTime.now(),
                                  firstDate: DateTime(1950),
                                  lastDate: DateTime.now(),
                                );
                                if (picked != null) {
                                  setDialogState(() => dateOfTransfer = picked);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _sectionBox(
                    title: 'Personal Information',
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: firstNameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'First Name *',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: middleNameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Middle Name',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: lastNameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Last Name *',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            width: 125,
                            child: DropdownButtonFormField<String>(
                              initialValue: extensionName,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Extension',
                              ),
                              items: _extensionNames
                                  .map((e) => DropdownMenuItem(
                                        value: e,
                                        child: Text(
                                          e.isEmpty ? 'None' : e,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setDialogState(() => extensionName = v);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.cake_outlined, size: 16),
                              label: Text(
                                birthdate == null
                                    ? 'Birthdate (YYYY-MM-DD) *'
                                    : 'Birthdate: ${_fmtDateYmd(birthdate!)}',
                                overflow: TextOverflow.ellipsis,
                              ),
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: ctx,
                                  initialDate: birthdate ?? DateTime(1998, 1, 1),
                                  firstDate: DateTime(1900),
                                  lastDate: DateTime.now(),
                                );
                                if (picked != null) {
                                  setDialogState(() => birthdate = picked);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: birthplaceCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Birthplace *',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: motherResCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Residence Of Mother Upon Birth',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: sex,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Sex *',
                              ),
                              items: _sexes
                                  .map((s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s,
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setDialogState(() => sex = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: gender,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Gender',
                              ),
                              items: _genders
                                  .map((g) => DropdownMenuItem(
                                      value: g,
                                      child: Text(g,
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setDialogState(() => gender = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: civilStatus,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Civil Status *',
                              ),
                              items: _civilStatuses
                                  .map((c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(c,
                                          overflow: TextOverflow.ellipsis)))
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
                      if (gender == 'Others') ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: genderOtherCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Specify Gender *',
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  _sectionBox(
                    title: 'Contact Information & Mail Address',
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: emailCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: mobileCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Mobile Number *',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: telephoneCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Telephone Number',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: regionCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Region *',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: provinceCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Province',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: cityMunCtrl,
                              decoration: const InputDecoration(
                                labelText: 'City / Municipality *',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: barangayCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Barangay *',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: zipCodeCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Zip Code',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: houseBlockLotCtrl,
                              decoration: const InputDecoration(
                                labelText: 'House/Block/Lot No.',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: streetCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Street',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: subdivisionCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Subdivision',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _sectionBox(
                    title: 'Identity Information',
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: bloodType,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Blood Type',
                              ),
                              items: _bloodTypes
                                  .map((b) => DropdownMenuItem(
                                        value: b,
                                        child: Text(
                                          b.isEmpty ? 'Select...' : b,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setDialogState(() => bloodType = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: heightCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Height (m)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: weightCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Weight (kg)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: citizenship,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Citizenship *',
                              ),
                              items: _citizenships
                                  .map((c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(c,
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setDialogState(() => citizenship = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: complexionCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Complexion',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<bool>(
                              initialValue: isVoter,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Voter *',
                              ),
                              items: const [
                                DropdownMenuItem(
                                    value: true, child: Text('Yes')),
                                DropdownMenuItem(
                                    value: false, child: Text('No')),
                              ],
                              onChanged: (v) {
                                if (v != null) setDialogState(() => isVoter = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<bool>(
                              initialValue: isResidentVoter,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Resident Voter *',
                              ),
                              items: const [
                                DropdownMenuItem(
                                    value: true, child: Text('Yes')),
                                DropdownMenuItem(
                                    value: false, child: Text('No')),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setDialogState(() => isResidentVoter = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: lastVotedYearCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Last Voted Year',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: ethnicity,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Ethnicity (Indigenous People)',
                              ),
                              items: _ethnicities
                                  .map((e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e,
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setDialogState(() => ethnicity = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: religion,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Religion',
                              ),
                              items: _religions
                                  .map((r) => DropdownMenuItem(
                                      value: r,
                                      child: Text(r,
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setDialogState(() => religion = v);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      if (ethnicity == 'Others' || religion == 'Others') ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (ethnicity == 'Others')
                              Expanded(
                                child: TextField(
                                  controller: ethnicityOtherCtrl,
                                  decoration: const InputDecoration(
                                    labelText:
                                        'Specify Ethnicity / IP Group *',
                                  ),
                                ),
                              ),
                            if (ethnicity == 'Others' && religion == 'Others')
                              const SizedBox(width: 10),
                            if (religion == 'Others')
                              Expanded(
                                child: TextField(
                                  controller: religionOtherCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'Specify Religion *',
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: occupationCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Occupation',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: education,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Highest Educational Attainment',
                              ),
                              items: _educationLevels
                                  .map((ed) => DropdownMenuItem(
                                        value: ed,
                                        child: Text(
                                          ed.isEmpty ? 'Select...' : ed,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setDialogState(() => education = v);
                                }
                              },
                            ),
                          ),
                        ],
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
                      final first = firstNameCtrl.text.trim();
                      final last = lastNameCtrl.text.trim();
                      final bplace = birthplaceCtrl.text.trim();
                      final mobile = mobileCtrl.text.trim();

                      if (first.isEmpty ||
                          last.isEmpty ||
                          birthdate == null ||
                          bplace.isEmpty ||
                          mobile.isEmpty) {
                        _toast(
                          'Please fill required fields: First Name, Last Name, Birthdate, Birthplace, and Mobile Number.',
                          isError: true,
                        );
                        return;
                      }

                      final resolvedGender = gender == 'Others'
                          ? genderOtherCtrl.text.trim()
                          : gender;
                      final resolvedEthnicity = ethnicity == 'Others'
                          ? ethnicityOtherCtrl.text.trim()
                          : ethnicity;
                      final resolvedReligion = religion == 'Others'
                          ? religionOtherCtrl.text.trim()
                          : religion;

                      if ((gender == 'Others' && resolvedGender.isEmpty) ||
                          (ethnicity == 'Others' &&
                              resolvedEthnicity.isEmpty) ||
                          (religion == 'Others' && resolvedReligion.isEmpty)) {
                        _toast(
                          'Please specify details for any "Others" selection.',
                          isError: true,
                        );
                        return;
                      }

                      setDialogState(() => saving = true);

                      final payload = {
                        'resident_type': residentType,
                        'date_of_transfer': dateOfTransfer == null
                            ? null
                            : _fmtDateYmd(dateOfTransfer!),
                        'first_name': first,
                        'middle_name': middleNameCtrl.text.trim(),
                        'last_name': last,
                        'extension_name': extensionName,
                        'birthdate': _fmtDateYmd(birthdate!),
                        'birthplace': bplace,
                        'residence_of_mother_upon_birth':
                            motherResCtrl.text.trim(),
                        'sex': sex,
                        'gender': resolvedGender,
                        'civil_status': civilStatus,
                        'email': emailCtrl.text.trim(),
                        'mobile_number': mobile,
                        'telephone_number': telephoneCtrl.text.trim(),
                        'region': regionCtrl.text.trim().isEmpty
                            ? 'Region IV-A (CALABARZON)'
                            : regionCtrl.text.trim(),
                        'province': provinceCtrl.text.trim(),
                        'city_municipality': cityMunCtrl.text.trim().isEmpty
                            ? 'City of Imus'
                            : cityMunCtrl.text.trim(),
                        'barangay': barangayCtrl.text.trim().isEmpty
                            ? 'Poblacion II-B'
                            : barangayCtrl.text.trim(),
                        'house_block_lot': houseBlockLotCtrl.text.trim(),
                        'street': streetCtrl.text.trim(),
                        'subdivision': subdivisionCtrl.text.trim(),
                        'zip_code': zipCodeCtrl.text.trim(),
                        'blood_type': bloodType,
                        'height_m': double.tryParse(heightCtrl.text.trim()),
                        'weight_kg': double.tryParse(weightCtrl.text.trim()),
                        'citizenship': citizenship,
                        'complexion': complexionCtrl.text.trim(),
                        'is_voter': isVoter,
                        'is_resident_voter': isResidentVoter,
                        'last_voted_year':
                            int.tryParse(lastVotedYearCtrl.text.trim()),
                        'ethnicity': resolvedEthnicity,
                        'religion': resolvedReligion,
                        'occupation': occupationCtrl.text.trim(),
                        'educational_attainment': education,
                        'status': 'Approved',
                        'is_archived': false,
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
                            ? 'Resident record updated.'
                            : 'Resident record added.');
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

  Widget _sectionBox({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: navy,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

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
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Archive Reason'),
                  items: const [
                    DropdownMenuItem(
                        value: 'Moved Out',
                        child: Text('Moved Out / Relocated')),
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