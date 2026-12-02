import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../screens/login_screen.dart';
import '../screens/modules/settings_view.dart';
import '../widgets/portal_widgets.dart';
import 'nav.dart';
import 'pages/accounting_page.dart';
import 'pages/inventory_page.dart';
import 'pages/overview_page.dart';
import 'pages/reports_page.dart';
import 'theme.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.canReturnToAdmin = false,
    this.userId = '',
    this.userEmail = '',
    this.userRole = 'official',
    this.fullName = 'Barangay Treasurer',
    this.position = 'Barangay Treasurer',
  });

  final bool canReturnToAdmin;
  final String userId;
  final String userEmail;
  final String userRole;
  final String fullName;
  final String position;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  NavItem current = NavItem.overview;
  bool _showSettings = false;
  late String _currentFullName;

  @override
  void initState() {
    super.initState();
    _currentFullName = widget.fullName;
  }

  void _go(NavItem i) => setState(() {
        _showSettings = false;
        current = i;
      });

  void _openSettings() => setState(() => _showSettings = true);

  void _backToAdmin() {
    Navigator.of(context).pop();
  }

  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsIndex = NavItem.values.length;

    return LayoutBuilder(
      builder: (context, box) {
        final mobile = box.maxWidth < 760;
        final isOverview = !_showSettings && current == NavItem.overview;
        final showTopBar = mobile || isOverview;

        return Scaffold(
          drawer: mobile
              ? Drawer(
                  child: SafeArea(
                    child: _TreasurerSideBar(
                      current: current,
                      showSettings: _showSettings,
                      canReturnToAdmin: widget.canReturnToAdmin,
                      onSelect: (item) {
                        Navigator.pop(context);
                        _go(item);
                      },
                      onSelectSettings: () {
                        Navigator.pop(context);
                        _openSettings();
                      },
                      onBackToAdmin: widget.canReturnToAdmin ? _backToAdmin : null,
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
                        child: _TreasurerSideBar(
                          current: current,
                          showSettings: _showSettings,
                          canReturnToAdmin: widget.canReturnToAdmin,
                          onSelect: _go,
                          onSelectSettings: _openSettings,
                          onBackToAdmin:
                              widget.canReturnToAdmin ? _backToAdmin : null,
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
                                  if (isOverview)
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
                              decoration: BoxDecoration(
                                color: panel,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: IndexedStack(
                                index: _showSettings
                                    ? settingsIndex
                                    : current.index,
                                children: [
                                  OverviewPage(onGo: _go),
                                  const AccountingPage(),
                                  const InventoryPage(),
                                  const ReportsPage(),
                                  SettingsView(
                                    userId: widget.userId,
                                    userEmail: widget.userEmail,
                                    userRole: widget.userRole,
                                    fullName: _currentFullName,
                                    position: widget.position,
                                    onProfileNameUpdated: (newName) {
                                      if (!mounted) return;
                                      setState(() => _currentFullName = newName);
                                    },
                                  ),
                                ],
                              ),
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
  }
}

class _TreasurerSideBar extends StatelessWidget {
  const _TreasurerSideBar({
    required this.current,
    required this.showSettings,
    required this.canReturnToAdmin,
    required this.onSelect,
    required this.onSelectSettings,
    required this.onLogout,
    this.onBackToAdmin,
  });

  final NavItem current;
  final bool showSettings;
  final bool canReturnToAdmin;
  final ValueChanged<NavItem> onSelect;
  final VoidCallback onSelectSettings;
  final VoidCallback onLogout;
  final VoidCallback? onBackToAdmin;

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
            for (final item in NavItem.values)
              _SideNavButton(
                icon: item.icon,
                label: item.label,
                active: !showSettings && item == current,
                onTap: () => onSelect(item),
              ),
            const SizedBox(height: 26),
            const Padding(
              padding: EdgeInsets.only(left: 3, bottom: 8),
              child: Text(
                'GENERAL',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ),
            _SideNavButton(
              icon: Icons.settings_outlined,
              label: 'User Settings',
              active: showSettings,
              onTap: onSelectSettings,
            ),
            if (canReturnToAdmin && onBackToAdmin != null)
              _SideNavButton(
                icon: Icons.arrow_back_rounded,
                label: 'Back to Admin',
                active: false,
                onTap: onBackToAdmin!,
              ),
            const Spacer(),
            _SideNavButton(
              icon: Icons.logout_rounded,
              label: 'Log out',
              active: false,
              onTap: onLogout,
              isDestructive: true,
            ),
          ],
        ),
      );
}

class _SideNavButton extends StatelessWidget {
  const _SideNavButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool isDestructive;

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
              Icon(icon, size: 22, color: itemColor),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: itemColor,
                    fontSize: 11.5,
                    fontWeight: active ? FontWeight.bold : FontWeight.w500,
                  ),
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