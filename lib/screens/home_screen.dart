import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  final String fullName;
  final String position;

  const HomeScreen({
    super.key,
    required this.fullName,
    required this.position,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String page = 'Dashboard';

  final entries = const [
    MenuEntry('Dashboard', Icons.home_rounded),
    MenuEntry('Resident Lists', Icons.person_outline_rounded),
    MenuEntry('Archive', Icons.inventory_2_outlined),
    MenuEntry('Inventory & Equipment', Icons.inventory_outlined),
    MenuEntry('Document Request', Icons.description_outlined),
    MenuEntry('Blotter & Cases', Icons.balance_outlined),
    MenuEntry('Announcements', Icons.notifications_none_rounded, badge: '5+'),
  ];

  void go(String value) => setState(() => page = value);

  // Sign out from Supabase and return to LoginScreen
  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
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
                        onSelect: (v) {
                          go(v);
                          Navigator.pop(context);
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
                                          icon: const Icon(Icons.menu,
                                              color: navy),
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
                                            widget.fullName,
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
        return const DashboardView();
      case 'Resident Lists':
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
        return const AnnouncementsView();
      case 'User Settings':
        return SettingsView(
          fullName: widget.fullName,
          position: widget.position,
        );
      default:
        return const DashboardView();
    }
  }
}

class SideBar extends StatelessWidget {
  final String selected;
  final List<MenuEntry> entries;
  final ValueChanged<String> onSelect;
  final VoidCallback onLogout;

  const SideBar({
    super.key,
    required this.selected,
    required this.entries,
    required this.onSelect,
    required this.onLogout,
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
                    errorBuilder: (_, __, ___) => const CircleAvatar(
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
              entry: const MenuEntry('User Settings', Icons.settings_outlined),
              active: selected == 'User Settings',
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

  const _SideButton({
    required this.entry,
    required this.active,
    required this.onTap,
    this.isDestructive = false,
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: navy,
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

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dashboard',
            style: TextStyle(
              color: navy,
              fontSize: 36,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) {
              final narrow = c.maxWidth < 610;
              final cards = const [
                StatCard(
                    'Registered Voters', '326', Icons.how_to_vote_outlined),
                StatCard('No. of Households', '131', Icons.house_outlined),
                StatCard('Total Population', '508', Icons.groups_rounded),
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
                        for (int i = 0; i < 3; i++) ...[
                          Expanded(child: SizedBox(height: 96, child: cards[i])),
                          if (i < 2) const SizedBox(width: 22),
                        ],
                      ],
                    );
            },
          ),
          const SizedBox(height: 22),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final narrow = c.maxWidth < 610;
                return narrow
                    ? const Column(
                        children: [
                          Expanded(flex: 2, child: MainGradientPanel()),
                          SizedBox(height: 12),
                          Expanded(child: AnnouncementPanel()),
                        ],
                      )
                    : const Row(
                        children: [
                          Expanded(flex: 7, child: MainGradientPanel()),
                          SizedBox(width: 24),
                          Expanded(flex: 3, child: AnnouncementPanel()),
                        ],
                      );
              },
            ),
          ),
        ],
      );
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
            Text(
              title,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value,
                  style: const TextStyle(color: Colors.white, fontSize: 31),
                ),
                Icon(icon, color: Colors.black87, size: 32),
              ],
            ),
          ],
        ),
      );
}

class MainGradientPanel extends StatelessWidget {
  const MainGradientPanel({super.key});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [navy, green],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(25),
        ),
      );
}

class AnnouncementPanel extends StatelessWidget {
  const AnnouncementPanel({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: navy,
          borderRadius: BorderRadius.circular(25),
        ),
        child: const Text(
          'Announcement',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      );
}