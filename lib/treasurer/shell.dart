import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../screens/login_screen.dart';
import 'nav.dart';
import 'pages/accounting_page.dart';
import 'pages/inventory_page.dart';
import 'pages/overview_page.dart';
import 'pages/reports_page.dart';
import 'theme.dart';
import 'widgets.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.canReturnToAdmin = false});

  final bool canReturnToAdmin;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  NavItem current = NavItem.overview;

  void _go(NavItem i) => setState(() => current = i);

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
    return LayoutBuilder(builder: (context, c) {
      // Wide screens: sidebar. Phones and tablets: bottom navigation bar.
      final wide = c.maxWidth >= 900;
      final compact = c.maxWidth < 600;
      return Scaffold(
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                backgroundColor: Colors.white,
                selectedIndex: current.index,
                onDestinationSelected: (i) => _go(NavItem.values[i]),
                destinations: [
                  for (final item in NavItem.values)
                    NavigationDestination(
                      icon: Icon(item.icon),
                      label: item.shortLabel,
                    ),
                ],
              ),
        body: Container(
          decoration: const BoxDecoration(gradient: verticalGradient),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(compact ? 8 : 16),
              child: Row(
                children: [
                  if (wide) ...[
                    SizedBox(
                      width: 270,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: _Sidebar(
                          current: current,
                          onSelect: _go,
                          onLogout: _logout,
                          onBackToAdmin:
                              widget.canReturnToAdmin ? _backToAdmin : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
                  Expanded(
                    child: Column(
                      children: [
                        if (!wide)
                          _PhoneTopBar(
                            onLogout: _logout,
                            onBackToAdmin:
                                widget.canReturnToAdmin ? _backToAdmin : null,
                          ),
                        // IndexedStack keeps each page's filters and tabs
                        // when you switch away and back.
                        Expanded(
                          child: IndexedStack(
                            index: current.index,
                            children: [
                              OverviewPage(onGo: _go),
                              const AccountingPage(),
                              const InventoryPage(),
                              const ReportsPage(),
                            ],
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
    });
  }
}

/// Seal and barangay name above the page on phones and tablets.
class _PhoneTopBar extends StatelessWidget {
  const _PhoneTopBar({required this.onLogout, this.onBackToAdmin});
  final VoidCallback onLogout;
  final VoidCallback? onBackToAdmin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(
        children: [
          const Seal(size: 36),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'POBLACION II-B',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
          if (onBackToAdmin != null)
            IconButton(
              onPressed: onBackToAdmin,
              tooltip: 'Back to Admin Portal',
              icon: const Icon(Icons.admin_panel_settings_outlined,
                  color: Colors.white, size: 20),
            ),
          IconButton(
            onPressed: onLogout,
            tooltip: 'Log out',
            icon: const Icon(Icons.logout, color: Colors.white, size: 20),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.current,
    required this.onSelect,
    required this.onLogout,
    this.onBackToAdmin,
  });
  final NavItem current;
  final ValueChanged<NavItem> onSelect;
  final VoidCallback onLogout;
  final VoidCallback? onBackToAdmin;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.panel,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Seal(size: 52),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'POBLACION II-B',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text('MENU',
                style: TextStyle(color: AppColors.muted, letterSpacing: 0.5)),
          ),
          for (final item in NavItem.values)
            _NavTile(
              item: item,
              selected: item == current,
              onTap: () => onSelect(item),
            ),
          const Spacer(),
          const Text('Treasurer Portal',
              style: TextStyle(color: AppColors.muted, fontSize: 11)),
          const SizedBox(height: 2),
          const Text(
            'Database: Supabase Connected',
            style: TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 12),
          if (onBackToAdmin != null) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onBackToAdmin,
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text('Back to Admin'),
              ),
            ),
            const SizedBox(height: 8),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout, size: 16),
              label: const Text('Log out'),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });
  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 5,
              height: 38,
              decoration: BoxDecoration(
                color: selected ? AppColors.navy : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 12),
            Icon(item.icon, color: AppColors.navy, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}