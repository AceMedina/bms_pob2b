import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/portal_widgets.dart';

typedef AccountRow = Map<String, dynamic>;

class SettingsView extends StatefulWidget {
  final String userId;
  final String userEmail;
  final String userRole;
  final String fullName;
  final String position;
  final ValueChanged<String>? onProfileNameUpdated;
  final VoidCallback? onAccountsChanged;

  const SettingsView({
    super.key,
    required this.fullName,
    required this.position,
    this.userId = '',
    this.userEmail = '',
    this.userRole = 'official',
    this.onProfileNameUpdated,
    this.onAccountsChanged,
  });

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  final _db = Supabase.instance.client;
  late final TextEditingController _nameCtrl;

  List<AccountRow> _accounts = [];
  List<dynamic> _officials = [];
  bool _loadingAccounts = false;
  bool _savingProfile = false;

  static const _positions = [
    'Super Admin',
    'Punong Barangay',
    'Barangay Kagawad',
    'SK Chairperson',
    'Barangay Secretary',
    'Barangay Treasurer',
    'Barangay Health Worker',
    'Administrative Staff',
  ];

  bool get _isSuperAdmin => widget.userRole.trim().toLowerCase() == 'super_admin';

  bool get _canManageAccounts =>
      _isSuperAdmin ||
      widget.userRole.trim().toLowerCase() == 'punong_barangay';

  List<AccountRow> get _pendingResetAccounts => _accounts
      .where((a) => a['reset_requested'] == true && _canModifyAccount(a))
      .toList();

  bool _canModifyAccount(AccountRow target) {
    if (_isSuperAdmin) return true;
    if (!_canManageAccounts) return false;
    final targetRole = (target['role'] ?? 'official').toString().toLowerCase();
    return targetRole != 'super_admin';
  }

  String _roleLabel(String role) {
    switch (role.toLowerCase()) {
      case 'super_admin':
        return 'Super Admin';
      case 'punong_barangay':
        return 'Punong Barangay';
      default:
        return 'Official / Staff';
    }
  }

  String _defaultRoleForPosition(String position) {
    final p = position.trim().toLowerCase();
    if (p == 'super admin' || p == 'super_admin') return 'super_admin';
    if (p == 'punong barangay') return 'punong_barangay';
    return 'official';
  }

  String _cleanRpcError(Object error, String fallback) {
    if (error is PostgrestException && error.message.isNotEmpty) {
      return error.message;
    }
    final raw = error.toString();
    const marker = 'message: ';
    final idx = raw.indexOf(marker);
    if (idx != -1) {
      final after = raw.substring(idx + marker.length);
      final endIdx = after.indexOf(', code:');
      return (endIdx != -1 ? after.substring(0, endIdx) : after).trim();
    }
    return fallback;
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String labelText,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
    String? hintText,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      decoration: standardInputDecoration(
        labelText: labelText,
        hintText: hintText,
        suffixIcon: IconButton(
          tooltip: obscureText ? 'Show password' : 'Hide password',
          onPressed: onToggleVisibility,
          icon: Icon(
            obscureText
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: const Color(0xFF4B5563),
            size: 20,
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.fullName);
    if (_canManageAccounts) {
      _loadAccountsAndDirectory();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAccountsAndDirectory() async {
    if (!_canManageAccounts ||
        widget.userId.isEmpty ||
        widget.userEmail.isEmpty) {
      return;
    }
    setState(() => _loadingAccounts = true);
    try {
      final res = await _db.rpc(
        'list_official_accounts',
        params: {
          'p_actor_id': widget.userId,
          'p_actor_email': widget.userEmail,
        },
      );
      final dirRows = await _db
          .from('officials')
          .select()
          .order('created_at', ascending: true);
      if (!mounted) return;
      final list = res is List
          ? res.map((e) => AccountRow.from(e as Map)).toList()
          : <AccountRow>[];
      setState(() {
        _accounts = list;
        _officials = dirRows;
        _loadingAccounts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingAccounts = false);
      _toast(
        _cleanRpcError(e, 'Failed to load official accounts.'),
        isError: true,
      );
    }
  }

  bool _isInDirectory(AccountRow acc) {
    final name = (acc['full_name'] ?? '').toString().trim().toLowerCase();
    for (final o in _officials) {
      if ((o['full_name'] ?? '').toString().trim().toLowerCase() == name) {
        return true;
      }
    }
    return false;
  }

  Future<void> _syncToDirectory(AccountRow acc) async {
    final name = (acc['full_name'] ?? '').toString().trim();
    final pos = (acc['position'] ?? '').toString().trim();
    final committee = (acc['committee'] ?? '').toString().trim();
    final active = acc['is_active'] != false;
    if (name.isEmpty) return;

    try {
      dynamic existing;
      for (final o in _officials) {
        if ((o['full_name'] ?? '').toString().trim().toLowerCase() ==
            name.toLowerCase()) {
          existing = o;
          break;
        }
      }
      if (existing != null) {
        await _db
            .from('officials')
            .update({
              'full_name': name,
              'position': pos,
              'committee': committee,
              'is_active': active,
            })
            .eq('id', existing['id']);
      } else {
        await _db.from('officials').insert({
          'full_name': name,
          'position': pos,
          'committee': committee,
          'is_active': active,
        });
      }
      await _loadAccountsAndDirectory();
      _toast('Synced $name with Officials Directory.');
    } catch (e) {
      _toast('Directory sync failed: $e', isError: true);
    }
  }

  void _toast(String msg, {bool isError = false}) {
    if (!mounted) return;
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
      if (_canManageAccounts &&
          widget.userId.isNotEmpty &&
          widget.userEmail.isNotEmpty) {
        await _db.rpc(
          'update_official_account',
          params: {
            'p_actor_id': widget.userId,
            'p_actor_email': widget.userEmail,
            'p_target_id': widget.userId,
            'p_full_name': updatedName,
            'p_position': widget.position,
            'p_committee': '',
            'p_email': widget.userEmail,
            'p_role': widget.userRole,
            'p_is_active': true,
          },
        );
        await _loadAccountsAndDirectory();
        widget.onAccountsChanged?.call();
      }

      widget.onProfileNameUpdated?.call(updatedName);
      if (!mounted) return;
      setState(() => _savingProfile = false);
      _toast('Profile saved.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _savingProfile = false);
      _toast(
        _cleanRpcError(e, 'Failed to update profile.'),
        isError: true,
      );
    }
  }

  void _showChangeOwnPasswordDialog() {
    if (widget.userId.isEmpty) {
      _toast(
        'Session ID missing. Please log out and log in again.',
        isError: true,
      );
      return;
    }

    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => StandardFormDialog(
          title: 'Change Password',
          saveLabel: 'Update Password',
          saving: saving,
          maxWidth: 440,
          helperText:
              'Enter your current password and choose a new password with at least 6 characters.',
          fields: [
            _passwordField(
              controller: currentCtrl,
              labelText: 'Current Password *',
              obscureText: obscureCurrent,
              onToggleVisibility: () =>
                  setDialogState(() => obscureCurrent = !obscureCurrent),
            ),
            _passwordField(
              controller: newCtrl,
              labelText: 'New Password *',
              hintText: 'At least 6 characters',
              obscureText: obscureNew,
              onToggleVisibility: () =>
                  setDialogState(() => obscureNew = !obscureNew),
            ),
            _passwordField(
              controller: confirmCtrl,
              labelText: 'Confirm New Password *',
              obscureText: obscureConfirm,
              onToggleVisibility: () =>
                  setDialogState(() => obscureConfirm = !obscureConfirm),
            ),
          ],
          onSave: () async {
            final currentPwd = currentCtrl.text;
            final newPwd = newCtrl.text;
            final confirmPwd = confirmCtrl.text;

            if (currentPwd.isEmpty) {
              _toast('Please enter your current password.', isError: true);
              return;
            }
            if (newPwd.length < 6) {
              _toast(
                'New password must be at least 6 characters.',
                isError: true,
              );
              return;
            }
            if (newPwd != confirmPwd) {
              _toast('New passwords do not match.', isError: true);
              return;
            }

            setDialogState(() => saving = true);
            try {
              await _db.rpc(
                'change_own_password',
                params: {
                  'p_user_id': widget.userId,
                  'p_current_password': currentPwd,
                  'p_new_password': newPwd,
                },
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              _toast('Your password has been updated.');
              await _loadAccountsAndDirectory();
              widget.onAccountsChanged?.call();
            } catch (e) {
              setDialogState(() => saving = false);
              _toast(
                _cleanRpcError(e, 'Could not change password.'),
                isError: true,
              );
            }
          },
        ),
      ),
    ).whenComplete(() {
      currentCtrl.dispose();
      newCtrl.dispose();
      confirmCtrl.dispose();
    });
  }

  void _openAccountDialog({AccountRow? existing}) {
    final isEdit = existing != null;
    if (isEdit && !_canModifyAccount(existing)) {
      _toast(
        'You do not have permission to modify a Super Admin account.',
        isError: true,
      );
      return;
    }

    final allowedPositions = _isSuperAdmin
        ? _positions
        : _positions.where((p) => p != 'Super Admin').toList();

    final allowedRoles = _isSuperAdmin
        ? const ['super_admin', 'punong_barangay', 'official']
        : const ['punong_barangay', 'official'];

    final nameCtrl = TextEditingController(
      text: isEdit ? (existing['full_name'] ?? '').toString() : '',
    );
    final emailCtrl = TextEditingController(
      text: isEdit ? (existing['email'] ?? '').toString() : '',
    );
    final committeeCtrl = TextEditingController(
      text: isEdit ? (existing['committee'] ?? '').toString() : '',
    );
    final passwordCtrl = TextEditingController();

    String pos = isEdit
        ? (existing['position'] ?? allowedPositions.first).toString()
        : allowedPositions.first;
    if (!allowedPositions.contains(pos)) {
      pos = allowedPositions.first;
    }

    String role = isEdit
        ? (existing['role'] ?? _defaultRoleForPosition(pos)).toString()
        : _defaultRoleForPosition(pos);
    if (!allowedRoles.contains(role)) {
      role = allowedRoles.last;
    }

    bool isActive = isEdit ? (existing['is_active'] != false) : true;
    bool requirePasswordChange = !isEdit;
    bool obscurePassword = true;
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => StandardFormDialog(
          title: isEdit ? 'Edit Official Account' : 'Create Official Account',
          maxWidth: 520,
          saveLabel: isEdit ? 'Save Changes' : 'Create Account',
          saving: saving,
          helperText:
              'Use internal portal emails (e.g., secretary@pob2b.local). Passwords are stored securely with bcrypt hashing and synced with official records.',
          fields: [
            TextField(
              controller: nameCtrl,
              decoration: standardInputDecoration(
                labelText: 'Full Name *',
                hintText: 'e.g., Hon. Juan Dela Cruz',
              ),
            ),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: standardInputDecoration(
                labelText: 'Internal Account Email *',
                hintText: 'e.g., jdelacruz@pob2b.local',
              ),
            ),
            FormTwoCol(
              left: DropdownButtonFormField<String>(
                initialValue: pos,
                isExpanded: true,
                decoration: standardDropdownDecoration('Official Position *'),
                items: allowedPositions
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setDialogState(() {
                    pos = v;
                    final inferred = _defaultRoleForPosition(v);
                    if (allowedRoles.contains(inferred)) {
                      role = inferred;
                    }
                  });
                },
              ),
              right: DropdownButtonFormField<String>(
                initialValue: role,
                isExpanded: true,
                decoration: standardDropdownDecoration('Access Role *'),
                items: allowedRoles
                    .map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(_roleLabel(r)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => role = v);
                },
              ),
            ),
            TextField(
              controller: committeeCtrl,
              decoration: standardInputDecoration(
                labelText: 'Committee / Assignment (optional)',
              ),
            ),
            if (!isEdit) ...[
              _passwordField(
                controller: passwordCtrl,
                labelText: 'Initial Password *',
                hintText: 'At least 6 characters',
                obscureText: obscurePassword,
                onToggleVisibility: () =>
                    setDialogState(() => obscurePassword = !obscurePassword),
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: line),
                ),
                child: CheckboxListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  value: requirePasswordChange,
                  onChanged: (v) =>
                      setDialogState(() => requirePasswordChange = v ?? true),
                  title: const Text(
                    'Require password change on first login',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ),
            ],
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: line),
              ),
              child: CheckboxListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                value: isActive,
                onChanged: (v) => setDialogState(() => isActive = v ?? true),
                title: const Text(
                  'Account Active (can log in)',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ),
          ],
          onSave: () async {
            final cleanName = nameCtrl.text.trim();
            final cleanEmail = emailCtrl.text.trim().toLowerCase();

            if (cleanName.isEmpty || cleanEmail.isEmpty) {
              _toast(
                'Full name and internal account email are required.',
                isError: true,
              );
              return;
            }
            if (!cleanEmail.contains('@')) {
              _toast(
                'Please enter a valid internal email (e.g., user@pob2b.local).',
                isError: true,
              );
              return;
            }
            if (!isEdit && passwordCtrl.text.length < 6) {
              _toast(
                'Initial password must be at least 6 characters.',
                isError: true,
              );
              return;
            }

            setDialogState(() => saving = true);
            try {
              if (isEdit) {
                await _db.rpc(
                  'update_official_account',
                  params: {
                    'p_actor_id': widget.userId,
                    'p_actor_email': widget.userEmail,
                    'p_target_id': existing['id'],
                    'p_full_name': cleanName,
                    'p_position': pos,
                    'p_committee': committeeCtrl.text.trim(),
                    'p_email': cleanEmail,
                    'p_role': role,
                    'p_is_active': isActive,
                  },
                );
              } else {
                await _db.rpc(
                  'create_official_account',
                  params: {
                    'p_actor_id': widget.userId,
                    'p_actor_email': widget.userEmail,
                    'p_full_name': cleanName,
                    'p_position': pos,
                    'p_committee': committeeCtrl.text.trim(),
                    'p_email': cleanEmail,
                    'p_password': passwordCtrl.text,
                    'p_role': role,
                    'p_is_active': isActive,
                    'p_must_change_password': requirePasswordChange,
                  },
                );
              }
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              _toast(
                isEdit
                    ? 'Official account updated.'
                    : 'Official account created.',
              );
              await _loadAccountsAndDirectory();
              widget.onAccountsChanged?.call();
            } catch (e) {
              setDialogState(() => saving = false);
              _toast(
                _cleanRpcError(e, 'Failed to save official account.'),
                isError: true,
              );
            }
          },
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      emailCtrl.dispose();
      committeeCtrl.dispose();
      passwordCtrl.dispose();
    });
  }

  void _openAdminResetPasswordDialog(AccountRow target) {
    if (!_canModifyAccount(target)) {
      _toast(
        'You do not have permission to reset a Super Admin password.',
        isError: true,
      );
      return;
    }

    final tempPwdCtrl = TextEditingController();
    final confirmPwdCtrl = TextEditingController();
    bool obscureTemp = true;
    bool obscureConfirm = true;
    bool saving = false;

    final targetName = (target['full_name'] ?? 'Official').toString();
    final targetEmail = (target['email'] ?? '').toString();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => StandardFormDialog(
          title: 'Reset Official Password',
          saveLabel: 'Issue Temp Password',
          saving: saving,
          maxWidth: 460,
          helperText:
              'Issuing a temporary password for $targetName ($targetEmail) clears their reset request and requires them to set a new password on next login.',
          fields: [
            _passwordField(
              controller: tempPwdCtrl,
              labelText: 'Temporary Password *',
              hintText: 'At least 6 characters',
              obscureText: obscureTemp,
              onToggleVisibility: () =>
                  setDialogState(() => obscureTemp = !obscureTemp),
            ),
            _passwordField(
              controller: confirmPwdCtrl,
              labelText: 'Confirm Temporary Password *',
              obscureText: obscureConfirm,
              onToggleVisibility: () =>
                  setDialogState(() => obscureConfirm = !obscureConfirm),
            ),
          ],
          onSave: () async {
            final tempPwd = tempPwdCtrl.text;
            final confirmPwd = confirmPwdCtrl.text;

            if (tempPwd.length < 6) {
              _toast(
                'Temporary password must be at least 6 characters.',
                isError: true,
              );
              return;
            }
            if (tempPwd != confirmPwd) {
              _toast('Temporary passwords do not match.', isError: true);
              return;
            }

            setDialogState(() => saving = true);
            try {
              await _db.rpc(
                'admin_reset_official_password',
                params: {
                  'p_actor_id': widget.userId,
                  'p_actor_email': widget.userEmail,
                  'p_target_id': target['id'],
                  'p_temp_password': tempPwd,
                },
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              _toast(
                'Temporary password issued for $targetName. Reset request cleared.',
              );
              await _loadAccountsAndDirectory();
              widget.onAccountsChanged?.call();
            } catch (e) {
              setDialogState(() => saving = false);
              _toast(
                _cleanRpcError(e, 'Failed to reset password.'),
                isError: true,
              );
            }
          },
        ),
      ),
    ).whenComplete(() {
      tempPwdCtrl.dispose();
      confirmPwdCtrl.dispose();
    });
  }

  Future<void> _toggleAccountActive(AccountRow target) async {
    if (!_canModifyAccount(target)) {
      _toast(
        'You do not have permission to change Super Admin status.',
        isError: true,
      );
      return;
    }
    if ((target['id'] ?? '').toString() == widget.userId) {
      _toast('You cannot deactivate your own active account.', isError: true);
      return;
    }

    final nextActive = target['is_active'] != true;
    try {
      await _db.rpc(
        'update_official_account',
        params: {
          'p_actor_id': widget.userId,
          'p_actor_email': widget.userEmail,
          'p_target_id': target['id'],
          'p_full_name': (target['full_name'] ?? '').toString(),
          'p_position': (target['position'] ?? '').toString(),
          'p_committee': (target['committee'] ?? '').toString(),
          'p_email': (target['email'] ?? '').toString(),
          'p_role': (target['role'] ?? 'official').toString(),
          'p_is_active': nextActive,
        },
      );
      _toast(
        nextActive ? 'Account activated.' : 'Account deactivated.',
      );
      await _loadAccountsAndDirectory();
      widget.onAccountsChanged?.call();
    } catch (e) {
      _toast(
        _cleanRpcError(e, 'Could not update account status.'),
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = _nameCtrl.text.trim().isEmpty
        ? widget.fullName
        : _nameCtrl.text.trim();
    final pendingResets = _pendingResetAccounts;

    return ModuleScaffold(
      title: 'User Settings',
      child: ListView(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      if (widget.userEmail.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${widget.userEmail} · ${_roleLabel(widget.userRole)}',
                          style: const TextStyle(
                            color: Color(0xFF4B5563),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FormTwoCol(
                  left: TextField(
                    controller: _nameCtrl,
                    readOnly: !_canManageAccounts,
                    onChanged: (_) => setState(() {}),
                    decoration: standardInputDecoration(
                      labelText: 'Full Name',
                    ).copyWith(
                      fillColor: _canManageAccounts ? Colors.white : panel,
                    ),
                  ),
                  right: TextFormField(
                    initialValue: widget.position.toUpperCase(),
                    readOnly: true,
                    decoration: standardInputDecoration(
                      labelText: 'Official Position',
                    ).copyWith(fillColor: panel),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _showChangeOwnPasswordDialog,
                      icon: const Icon(Icons.lock_reset_rounded, size: 18),
                      label: const Text('Change Password'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: navy,
                        side: const BorderSide(color: navy),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                        shape: const StadiumBorder(),
                      ),
                    ),
                    if (_canManageAccounts)
                      PrimaryPillButton(
                        label: _savingProfile ? 'Saving...' : 'Save Changes',
                        onPressed: _saveCurrentProfile,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_canManageAccounts && pendingResets.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.orange.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.notification_important_rounded,
                        color: Colors.orange.shade800,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Pending Password Reset Requests (${pendingResets.length})',
                          style: TextStyle(
                            color: Colors.orange.shade900,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...pendingResets.map(
                    (req) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${req['full_name']} (${req['email']}) — ${req['position']}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF1F2937),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: () => _openAdminResetPasswordDialog(req),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.orange.shade800,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            child: const Text(
                              'Issue Temp Password',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_canManageAccounts) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Barangay Officials & Portal Accounts',
                        style: TextStyle(
                          color: navy,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Linked official accounts & signatory records for Barangay Poblacion II-B',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                PrimaryPillButton(
                  label: '+ Add Official Account',
                  onPressed: () => _openAccountDialog(),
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
                      'OFFICIAL NAME',
                      textAlign: TextAlign.left,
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
                      'PORTAL EMAIL',
                      textAlign: TextAlign.left,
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
                      'POSITION & ROLE',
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
                    flex: 4,
                    child: Text(
                      'ACTIONS',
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
            if (_loadingAccounts)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_accounts.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No official accounts found.',
                    style: TextStyle(color: Colors.black54),
                  ),
                ),
              )
            else
              ...List.generate(_accounts.length, (i) {
                final acc = _accounts[i];
                final name = (acc['full_name'] ?? '').toString();
                final email = (acc['email'] ?? '').toString();
                final pos = (acc['position'] ?? '').toString();
                final role = (acc['role'] ?? 'official').toString();
                final active = acc['is_active'] != false;
                final resetReq = acc['reset_requested'] == true;
                final mustChange = acc['must_change_password'] == true;
                final editable = _canModifyAccount(acc);
                final isSelf = (acc['id'] ?? '').toString() == widget.userId;
                final inDirectory = _isInDirectory(acc);

                return Container(
                  constraints: const BoxConstraints(minHeight: 58),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: resetReq
                        ? const Color(0xFFFFFBEB)
                        : (i.isEven ? Colors.white : const Color(0xFFF9F9F9)),
                    border: const Border(bottom: BorderSide(color: line)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (resetReq)
                              Text(
                                'Reset requested',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.orange.shade800,
                                ),
                              )
                            else if (mustChange)
                              const Text(
                                'Temp password active',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: navy,
                                ),
                              )
                            else if (role != 'super_admin')
                              Text(
                                inDirectory
                                    ? 'Linked to Directory'
                                    : 'Not in Directory',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: inDirectory
                                      ? green
                                      : Colors.black45,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              pos,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: navy,
                              ),
                            ),
                            Text(
                              _roleLabel(role),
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
                      Expanded(
                        flex: 2,
                        child: Text(
                          active ? 'Active' : 'Inactive',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: active ? green : Colors.red.shade700,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: editable
                            ? Center(
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      TextButton(
                                        onPressed: () =>
                                            _openAccountDialog(existing: acc),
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
                                        onPressed: () =>
                                            _openAdminResetPasswordDialog(acc),
                                        style: TextButton.styleFrom(
                                          foregroundColor: resetReq
                                              ? Colors.orange.shade800
                                              : navy,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                          ),
                                          minimumSize: Size.zero,
                                        ),
                                        child: const Text(
                                          'Reset Password',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ),
                                      if (role != 'super_admin' &&
                                          !inDirectory) ...[
                                        const Text(
                                          '|',
                                          style:
                                              TextStyle(color: Colors.black26),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              _syncToDirectory(acc),
                                          style: TextButton.styleFrom(
                                            foregroundColor: green,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            minimumSize: Size.zero,
                                          ),
                                          child: const Text(
                                            'Link Directory',
                                            style: TextStyle(fontSize: 12),
                                          ),
                                        ),
                                      ],
                                      if (!isSelf) ...[
                                        const Text(
                                          '|',
                                          style:
                                              TextStyle(color: Colors.black26),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              _toggleAccountActive(acc),
                                          style: TextButton.styleFrom(
                                            foregroundColor: active
                                                ? Colors.red.shade700
                                                : green,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            minimumSize: Size.zero,
                                          ),
                                          child: Text(
                                            active ? 'Deactivate' : 'Activate',
                                            style:
                                                const TextStyle(fontSize: 12),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              )
                            : const Center(
                                child: Text(
                                  'Protected (Super Admin)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.black45,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }
}