import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/portal_widgets.dart';

class SettingsView extends StatefulWidget {
  final String fullName;
  final String position;

  const SettingsView({
    super.key,
    required this.fullName,
    required this.position,
  });

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final _db = Supabase.instance.client;
  late final TextEditingController _nameCtrl;

  List<dynamic> _officials = [];
  bool _loading = true;
  bool _savingProfile = false;

  static const _positions = [
    'Punong Barangay',
    'Barangay Kagawad',
    'SK Chairperson',
    'Barangay Secretary',
    'Barangay Treasurer',
    'Barangay Health Worker',
    'Administrative Staff',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.fullName);
    _loadOfficials();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadOfficials() async {
    setState(() => _loading = true);
    try {
      final rows = await _db
          .from('officials')
          .select()
          .order('created_at', ascending: true);
      if (!mounted) return;
      setState(() {
        _officials = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _toast('Failed to load officials directory: $e', isError: true);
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

  Future<void> _saveCurrentProfile() async {
    final updatedName = _nameCtrl.text.trim();
    if (_savingProfile || updatedName.isEmpty) return;

    setState(() => _savingProfile = true);
    try {
      dynamic existing;
      for (final o in _officials) {
        if ((o['full_name'] ?? '').toString().trim().toLowerCase() ==
            widget.fullName.trim().toLowerCase()) {
          existing = o;
          break;
        }
      }

      if (existing != null) {
        await _db
            .from('officials')
            .update({'full_name': updatedName})
            .eq('id', existing['id']);
      } else {
        await _db.from('officials').insert({
          'full_name': updatedName,
          'position': widget.position,
          'is_active': true,
        });
      }

      if (!mounted) return;
      setState(() => _savingProfile = false);
      _toast('Profile saved to Barangay Poblacion II-B directory.');
      _loadOfficials();
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingProfile = false);
      _toast('Failed to update profile: $e', isError: true);
    }
  }

  Future<void> _deleteOfficial(dynamic official) async {
    try {
      await _db.from('officials').delete().eq('id', official['id']);
      _toast('Official removed from directory.');
      _loadOfficials();
    } catch (e) {
      _toast('Could not remove official: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _nameCtrl.text.trim().isEmpty
        ? widget.fullName
        : _nameCtrl.text.trim();

    return ModuleScaffold(
      title: 'User Settings',
      child: ListView(
        children: [
          Center(
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 34,
                  backgroundColor: navy,
                  child: Icon(Icons.person, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 12),
                Text(
                  displayName,
                  style: const TextStyle(
                    color: navy,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.position.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nameCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Full Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: widget.position.toUpperCase(),
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Official Position',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: PrimaryPillButton(
              label: _savingProfile ? 'Saving...' : 'Save Changes',
              onPressed: _saveCurrentProfile,
            ),
          ),
          const Divider(height: 36),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Barangay Poblacion II-B Officials Directory',
                  style: TextStyle(
                    color: navy,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              PrimaryPillButton(
                label: '+ Add Official',
                onPressed: () => _officialDialog(),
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
                  flex: 1,
                  child: Text(
                    'NO.',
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
                    'OFFICIAL NAME',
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
                    'POSITION',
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
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_officials.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No barangay officials encoded yet.',
                  style: TextStyle(color: Colors.black54),
                ),
              ),
            )
          else
            ...List.generate(_officials.length, (i) {
              final o = _officials[i];
              final name = (o['full_name'] ?? '').toString();
              final pos = (o['position'] ?? '').toString();
              final active = o['is_active'] != false;

              return Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: i.isEven ? Colors.white : const Color(0xFFF9F9F9),
                  border: const Border(bottom: BorderSide(color: line)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 1,
                      child: Text(
                        '${i + 1}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Expanded(
                      flex: 4,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          name,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          pos,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        active ? 'Active' : 'Inactive',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: active ? green : Colors.black54,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Center(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TextButton(
                                onPressed: () => _officialDialog(existing: o),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  minimumSize: Size.zero,
                                ),
                                child: const Text(
                                  'Edit',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                              const Text(
                                '|',
                                style: TextStyle(color: Colors.black26),
                              ),
                              TextButton(
                                onPressed: () => _deleteOfficial(o),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red.shade700,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  minimumSize: Size.zero,
                                ),
                                child: const Text(
                                  'Remove',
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
            }),
        ],
      ),
    );
  }

  void _officialDialog({dynamic existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(
      text: isEdit ? (existing['full_name'] ?? '').toString() : '',
    );
    final committeeCtrl = TextEditingController(
      text: isEdit ? (existing['committee'] ?? '').toString() : '',
    );
    String pos = isEdit
        ? (existing['position'] ?? _positions.first).toString()
        : _positions.first;
    if (!_positions.contains(pos)) pos = _positions.first;
    bool isActive = isEdit ? (existing['is_active'] != false) : true;
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            isEdit ? 'Edit Barangay Official' : 'Add Barangay Official',
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Full Name (e.g., Hon. Juan Dela Cruz) *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: pos,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Position *',
                    border: OutlineInputBorder(),
                  ),
                  items: _positions
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => pos = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: committeeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Committee / Assignment (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 6),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: isActive,
                  onChanged: (v) => setDialogState(() => isActive = v ?? true),
                  title: const Text(
                    'Currently Active in Term',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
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
                      if (nameCtrl.text.trim().isEmpty) {
                        _toast(
                          'Please enter the official\'s full name.',
                          isError: true,
                        );
                        return;
                      }
                      setDialogState(() => saving = true);

                      final payload = {
                        'full_name': nameCtrl.text.trim(),
                        'position': pos,
                        'committee': committeeCtrl.text.trim(),
                        'is_active': isActive,
                      };

                      try {
                        if (isEdit) {
                          await _db
                              .from('officials')
                              .update(payload)
                              .eq('id', existing['id']);
                        } else {
                          await _db.from('officials').insert(payload);
                        }
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        _toast(
                          isEdit ? 'Official updated.' : 'Official added.',
                        );
                        _loadOfficials();
                      } catch (e) {
                        setDialogState(() => saving = false);
                        _toast('Failed to save official: $e', isError: true);
                      }
                    },
              child: Text(saving ? 'Saving...' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
