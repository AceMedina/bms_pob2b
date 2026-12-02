import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../treasurer/shell.dart';
import '../treasurer/theme.dart';
import '../widgets/portal_widgets.dart';
import 'login_screen.dart';
import 'modules/announcements_view.dart';
import 'modules/archive_view.dart';
import 'modules/blotter_view.dart';
import 'modules/document_requests_view.dart';
import 'modules/inventory_view.dart';
import 'modules/residents_view.dart';
import 'modules/settings_view.dart';

class MenuEntry {
  final String title;
  final IconData icon;
  final String? badge;

  const MenuEntry(this.title, this.icon, {this.badge});
}

class HomeScreen extends StatefulWidget {
  final String userId;
  final String userEmail;
  final String userRole;
  final String fullName;
  final String position;
  final bool mustChangePassword;

  const HomeScreen({
    super.key,
    required this.fullName,
    required this.position,
    this.userId = '',
    this.userEmail = '',
    this.userRole = 'official',
    this.mustChangePassword = false,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String page = 'Dashboard';
  int _activeAnnouncementCount = 0;
  int _pendingPasswordResetCount = 0;
  late String _currentFullName;

  String get _normalizedRole {
    final r = widget.userRole.trim().toLowerCase();
    if (r == 'super_admin' || r == 'punong_barangay' || r == 'official') {
      return r;
    }
    final p = widget.position.trim().toLowerCase();
    if (p.contains('super_admin') ||
        p.contains('super admin') ||
        p.contains('superadmin')) {
      return 'super_admin';
    }
    if (p == 'punong barangay' || p.contains('barangay captain')) {
      return 'punong_barangay';
    }
    return 'official';
  }

  bool get _isSuperAdmin => _normalizedRole == 'super_admin';

  bool get _canManageAccounts =>
      _normalizedRole == 'super_admin' || _normalizedRole == 'punong_barangay';

  bool get _canAccessTreasurer =>
      _normalizedRole == 'super_admin' || _normalizedRole == 'punong_barangay';

  @override
  void initState() {
    super.initState();
    _currentFullName = widget.fullName;
    _loadBadgeCounts();
  }

  Future<void> _loadBadgeCounts() async {
    final db = Supabase.instance.client;
    try {
      final rows = await db
          .from('announcements')
          .select('id')
          .eq('is_archived', false);

      int resetCount = 0;
      if (_canManageAccounts &&
          widget.userId.isNotEmpty &&
          widget.userEmail.isNotEmpty) {
        final accounts = await db.rpc(
          'list_official_accounts',
          params: {
            'p_actor_id': widget.userId,
            'p_actor_email': widget.userEmail,
          },
        );
        if (accounts is List) {
          for (final item in accounts) {
            if (item is Map && item['reset_requested'] == true) {
              final targetRole =
                  (item['role'] ?? 'official').toString().toLowerCase();
              if (!_isSuperAdmin && targetRole == 'super_admin') continue;
              resetCount++;
            }
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _activeAnnouncementCount = rows.length;
        _pendingPasswordResetCount = resetCount;
      });
    } catch (_) {}
  }

  List<MenuEntry> get entries => [
        const MenuEntry('Dashboard', Icons.home_rounded),
        const MenuEntry('Resident Profiling', Icons.person_outline_rounded),
        const MenuEntry('Document Request', Icons.description_outlined),
        const MenuEntry('Blotter & Cases', Icons.balance_outlined),
        const MenuEntry('Inventory & Equipment', Icons.inventory_outlined),
        if (_canAccessTreasurer)
          const MenuEntry(
            'Treasurer Portal',
            Icons.account_balance_wallet_outlined,
          ),
        const MenuEntry('Archive', Icons.inventory_2_outlined),
        MenuEntry(
          'Announcements',
          Icons.notifications_none_rounded,
          badge: _activeAnnouncementCount > 0
              ? '$_activeAnnouncementCount'
              : null,
        ),
      ];

  void go(String value) {
    if (value == 'Treasurer Portal') {
      _openTreasurerPortal();
      return;
    }
    setState(() => page = value);
    _loadBadgeCounts();
  }

  void _openTreasurerPortal() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Theme(
          data: buildTheme(),
          child: AppShell(
            canReturnToAdmin: true,
            userId: widget.userId,
            userEmail: widget.userEmail,
            userRole: _normalizedRole,
            fullName: _currentFullName,
            position: widget.position,
          ),
        ),
      ),
    );
  }

  void _logout() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final mobile = box.maxWidth < 760;
          final isDashboard = page == 'Dashboard';
          final showTopBar = mobile || isDashboard;

          return Scaffold(
            drawer: mobile
                ? Drawer(
                    child: SafeArea(
                      child: SideBar(
                        selected: page,
                        entries: entries,
                        settingsBadge: _pendingPasswordResetCount > 0
                            ? '$_pendingPasswordResetCount'
                            : null,
                        onSelect: (v) {
                          Navigator.pop(context);
                          go(v);
                        },
                        onLogout: _logout,
                      ),
                    ),
                  )
                : null,
            body: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF102A49), Color(0xFF153B3B), green],
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.all(mobile ? 10 : 20),
                  child: Row(
                    children: [
                      if (!mobile) ...[
                        SizedBox(
                          width: 218,
                          child: SideBar(
                            selected: page,
                            entries: entries,
                            settingsBadge: _pendingPasswordResetCount > 0
                                ? '$_pendingPasswordResetCount'
                                : null,
                            onSelect: go,
                            onLogout: _logout,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          children: [
                            if (showTopBar) ...[
                              Container(
                                height: mobile ? 58 : 84,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                decoration: BoxDecoration(
                                  color: panel,
                                  borderRadius: BorderRadius.circular(23),
                                ),
                                child: Row(
                                  children: [
                                    if (mobile) ...[
                                      Builder(
                                        builder: (ctx) => IconButton(
                                          onPressed: () =>
                                              Scaffold.of(ctx).openDrawer(),
                                          icon: const Icon(
                                            Icons.menu,
                                            color: navy,
                                          ),
                                        ),
                                      ),
                                      const Text(
                                        'POBLACION II-B',
                                        style: TextStyle(
                                          color: navy,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                    const Spacer(),
                                    if (isDashboard)
                                      Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            _currentFullName,
                                            style: const TextStyle(
                                              color: navy,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                          Text(
                                            widget.position.toUpperCase(),
                                            style: const TextStyle(
                                              color: Colors.black54,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                clipBehavior: Clip.antiAlias,
                                padding: isDashboard
                                    ? EdgeInsets.all(mobile ? 16 : 30)
                                    : EdgeInsets.zero,
                                decoration: BoxDecoration(
                                  color: panel,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: _pageBody(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );

  Widget _pageBody() {
    switch (page) {
      case 'Dashboard':
        return DashboardView(onNavigate: go);
      case 'Resident Profiling':
        return const ResidentsView();
      case 'Archive':
        return const ArchiveView();
      case 'Inventory & Equipment':
        return const InventoryView();
      case 'Document Request':
        return const DocumentRequestsView();
      case 'Blotter & Cases':
        return const BlotterView();
      case 'Announcements':
        return AnnouncementsView(postedBy: _currentFullName);
      case 'User Settings':
        return SettingsView(
          userId: widget.userId,
          userEmail: widget.userEmail,
          userRole: _normalizedRole,
          fullName: _currentFullName,
          position: widget.position,
          onProfileNameUpdated: (newName) {
            if (!mounted) return;
            setState(() => _currentFullName = newName);
          },
          onAccountsChanged: _loadBadgeCounts,
        );
      default:
        return DashboardView(onNavigate: go);
    }
  }
}

class SideBar extends StatelessWidget {
  final String selected;
  final List<MenuEntry> entries;
  final String? settingsBadge;
  final ValueChanged<String> onSelect;
  final VoidCallback onLogout;

  const SideBar({
    super.key,
    required this.selected,
    required this.entries,
    required this.onSelect,
    required this.onLogout,
    this.settingsBadge,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(15, 15, 11, 18),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipOval(
                  child: Image.asset(
                    'assets/images/pob2blogo.png',
                    width: 55,
                    height: 55,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const CircleAvatar(
                      radius: 27,
                      backgroundColor: navy,
                      child: Icon(Icons.account_balance, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'POBLACION II-B',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    maxLines: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const Padding(
              padding: EdgeInsets.only(left: 3, bottom: 8),
              child: Text(
                'MENU',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ),
            ...entries.map(
              (e) => _SideButton(
                entry: e,
                active: selected == e.title,
                onTap: () => onSelect(e.title),
              ),
            ),
            const SizedBox(height: 26),
            const Padding(
              padding: EdgeInsets.only(left: 3, bottom: 8),
              child: Text(
                'GENERAL',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ),
            _SideButton(
              entry: MenuEntry(
                'User Settings',
                Icons.settings_outlined,
                badge: settingsBadge,
              ),
              active: selected == 'User Settings',
              badgeColor: settingsBadge != null ? Colors.orange.shade800 : navy,
              onTap: () => onSelect('User Settings'),
            ),
            const Spacer(),
            _SideButton(
              entry: const MenuEntry('Log out', Icons.logout_rounded),
              active: false,
              onTap: onLogout,
              isDestructive: true,
            ),
          ],
        ),
      );
}

class _SideButton extends StatelessWidget {
  final MenuEntry entry;
  final bool active;
  final VoidCallback onTap;
  final bool isDestructive;
  final Color badgeColor;

  const _SideButton({
    required this.entry,
    required this.active,
    required this.onTap,
    this.isDestructive = false,
    this.badgeColor = navy,
  });

  @override
  Widget build(BuildContext context) {
    final itemColor = isDestructive ? Colors.red.shade700 : navy;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: SizedBox(
          height: 38,
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 5,
                height: active ? 29 : 0,
                decoration: BoxDecoration(
                  color: itemColor,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(width: 8),
              Icon(entry.icon, size: 22, color: itemColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  entry.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: itemColor,
                    fontSize: 11.5,
                    fontWeight: active ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
              ),
              if (entry.badge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    entry.badge!,
                    style: const TextStyle(color: Colors.white, fontSize: 8),
                  ),
                ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

class DashboardView extends StatefulWidget {
  final ValueChanged<String> onNavigate;

  const DashboardView({super.key, required this.onNavigate});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final _db = Supabase.instance.client;
  bool _loading = true;

  int _totalPopulation = 0;
  int _registeredVoters = 0;
  int _residentVoters = 0;
  int _seniorCitizens = 0;

  int _activeDocs = 0;
  int _urgentDocs = 0;
  int _readyDocs = 0;
  int _releasedDocs = 0;
  int _activeBlotters = 0;
  int _inventoryItems = 0;

  List<dynamic> _latestAnnouncements = [];

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _db
            .from('residents')
            .select('is_voter, is_resident_voter, birthdate')
            .eq('is_archived', false),
        _db
            .from('document_requests')
            .select('status, target_release_date')
            .eq('is_archived', false),
        _db
            .from('blotter_cases')
            .select('id')
            .eq('is_archived', false)
            .inFilter('status', ['For Review', 'Scheduled Mediation']),
        _db.from('inventory_items').select('id').eq('is_archived', false),
        _db
            .from('announcements')
            .select()
            .eq('is_archived', false)
            .order('created_at', ascending: false)
            .limit(5),
      ]);

      final residents = results[0] as List;
      final docs = results[1] as List;
      final blotters = results[2] as List;
      final inventory = results[3] as List;
      final announcements = results[4] as List;

      int voters = 0;
      int resVoters = 0;
      int seniors = 0;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      for (final r in residents) {
        if (r['is_voter'] == true) voters++;
        if (r['is_resident_voter'] == true) resVoters++;

        if (r['birthdate'] != null) {
          final bday = DateTime.tryParse(r['birthdate'].toString());
          if (bday != null) {
            int age = now.year - bday.year;
            if (now.month < bday.month ||
                (now.month == bday.month && now.day < bday.day)) {
              age--;
            }
            if (age >= 60) seniors++;
          }
        }
      }

      int activeDocs = 0;
      int urgentDocs = 0;
      int readyDocs = 0;
      int releasedDocs = 0;

      for (final d in docs) {
        final status = (d['status'] ?? 'Pending').toString();
        if (status == 'Released') {
          releasedDocs++;
          continue;
        }
        if (status == 'Rejected') continue;

        activeDocs++;
        if (status == 'Ready for Pick-up') readyDocs++;

        final rawTarget = d['target_release_date']?.toString();
        final target = rawTarget != null ? DateTime.tryParse(rawTarget) : null;
        if (target != null) {
          final due = DateTime(target.year, target.month, target.day);
          if (due.difference(today).inDays <= 0) {
            urgentDocs++;
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _totalPopulation = residents.length;
        _registeredVoters = voters;
        _residentVoters = resVoters;
        _seniorCitizens = seniors;
        _activeDocs = activeDocs;
        _urgentDocs = urgentDocs;
        _readyDocs = readyDocs;
        _releasedDocs = releasedDocs;
        _activeBlotters = blotters.length;
        _inventoryItems = inventory.length;
        _latestAnnouncements = announcements;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to refresh dashboard metrics: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final docSubtitle = _loading
        ? '2-day processing & pick-up tracker'
        : '$_urgentDocs due today/overdue · $_readyDocs ready · $_releasedDocs released';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Dashboard',
              style: TextStyle(
                color: navy,
                fontSize: 36,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Refresh dashboard',
              onPressed: _loadDashboard,
              icon: const Icon(Icons.refresh_rounded, color: navy),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            final narrow = c.maxWidth < 720;
            final cards = [
              StatCard(
                'Total Population',
                _loading ? '...' : '$_totalPopulation',
                Icons.groups_rounded,
              ),
              StatCard(
                'Registered Voters',
                _loading ? '...' : '$_registeredVoters',
                Icons.how_to_vote_outlined,
              ),
              StatCard(
                'Resident Voters',
                _loading ? '...' : '$_residentVoters',
                Icons.verified_user_outlined,
              ),
              StatCard(
                'Senior Citizens',
                _loading ? '...' : '$_seniorCitizens',
                Icons.elderly_outlined,
              ),
            ];
            return narrow
                ? Column(
                    children: cards
                        .map(
                          (x) => Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: SizedBox(height: 82, child: x),
                          ),
                        )
                        .toList(),
                  )
                : Row(
                    children: [
                      for (int i = 0; i < cards.length; i++) ...[
                        Expanded(child: SizedBox(height: 96, child: cards[i])),
                        if (i < cards.length - 1) const SizedBox(width: 16),
                      ],
                    ],
                  );
          },
        ),
        const SizedBox(height: 22),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              final narrow = c.maxWidth < 720;
              final opsPanel = MainGradientPanel(
                loading: _loading,
                activeDocs: _activeDocs,
                docSubtitle: docSubtitle,
                activeBlotters: _activeBlotters,
                inventoryItems: _inventoryItems,
                onNavigate: widget.onNavigate,
              );
              final newsPanel = AnnouncementPanel(
                loading: _loading,
                announcements: _latestAnnouncements,
                onViewAll: () => widget.onNavigate('Announcements'),
              );

              return narrow
                  ? Column(
                      children: [
                        Expanded(flex: 2, child: opsPanel),
                        const SizedBox(height: 12),
                        Expanded(child: newsPanel),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(flex: 7, child: opsPanel),
                        const SizedBox(width: 24),
                        Expanded(flex: 3, child: newsPanel),
                      ],
                    );
            },
          ),
        ),
      ],
    );
  }
}

class StatCard extends StatelessWidget {
  final String title, value;
  final IconData icon;

  const StatCard(this.title, this.value, this.icon, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [navy, green],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(23),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 4,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title,
                style: const TextStyle(color: Colors.white, fontSize: 12)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value,
                  style: const TextStyle(color: Colors.white, fontSize: 31),
                ),
                Icon(icon, color: Colors.white70, size: 30),
              ],
            ),
          ],
        ),
      );
}

class MainGradientPanel extends StatelessWidget {
  final bool loading;
  final int activeDocs;
  final String docSubtitle;
  final int activeBlotters;
  final int inventoryItems;
  final ValueChanged<String> onNavigate;

  const MainGradientPanel({
    super.key,
    required this.loading,
    required this.activeDocs,
    required this.docSubtitle,
    required this.activeBlotters,
    required this.inventoryItems,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [navy, green],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(25),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Barangay Operations Overview',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Quick access to active barangay services and pending queues',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ListView(
                children: [
                  _QueueTile(
                    icon: Icons.description_outlined,
                    title: 'Active Document Requests',
                    subtitle: docSubtitle,
                    count: loading ? '...' : '$activeDocs',
                    onTap: () => onNavigate('Document Request'),
                  ),
                  const SizedBox(height: 12),
                  _QueueTile(
                    icon: Icons.balance_outlined,
                    title: 'Active Blotter & Mediation Cases',
                    subtitle: 'For review or scheduled Lupon mediation',
                    count: loading ? '...' : '$activeBlotters',
                    onTap: () => onNavigate('Blotter & Cases'),
                  ),
                  const SizedBox(height: 12),
                  _QueueTile(
                    icon: Icons.inventory_outlined,
                    title: 'Tracked Equipment & Vehicles',
                    subtitle: 'Tents, chairs, medical gear & barangay vehicle',
                    count: loading ? '...' : '$inventoryItems',
                    onTap: () => onNavigate('Inventory & Equipment'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _QueueTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String count;
  final VoidCallback onTap;

  const _QueueTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 26),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      subtitle,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  count,
                  style: const TextStyle(
                    color: navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class AnnouncementPanel extends StatelessWidget {
  final bool loading;
  final List<dynamic> announcements;
  final VoidCallback onViewAll;

  const AnnouncementPanel({
    super.key,
    required this.loading,
    required this.announcements,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: navy,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Announcements',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white70,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(50, 28),
                  ),
                  child: const Text('See all', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: loading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : announcements.isEmpty
                      ? const Center(
                          child: Text(
                            'No announcements yet.',
                            style:
                                TextStyle(color: Colors.white60, fontSize: 12),
                          ),
                        )
                      : ListView.separated(
                          itemCount: announcements.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final a = announcements[i];
                            return Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (a['category'] ?? 'Advisory')
                                        .toString()
                                        .toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    (a['title'] ?? '').toString(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12.5,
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