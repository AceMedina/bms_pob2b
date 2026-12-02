import 'package:flutter/material.dart';
import '../widgets/portal_widgets.dart';
import 'chat/chat_panel.dart';
import 'resident_pages.dart';

const residentGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [navy, green],
);

bool isCompact(BuildContext context) => MediaQuery.sizeOf(context).width < 600;

enum ResidentNav {
  announcements('Announcements', 'News', Icons.notifications_none),
  calendar('Calendar of Events', 'Events', Icons.event_outlined),
  inventory('Inventory', 'Inventory', Icons.inbox_outlined),
  certificates('Available Certificates', 'Certificates', Icons.description_outlined),
  about('About the Barangay', 'About', Icons.info_outline);

  const ResidentNav(this.label, this.shortLabel, this.icon);
  final String label, shortLabel;
  final IconData icon;
}

class ResidentShell extends StatefulWidget {
  const ResidentShell({super.key});

  @override
  State<ResidentShell> createState() => _ResidentShellState();
}

class _ResidentShellState extends State<ResidentShell> {
  ResidentNav current = ResidentNav.announcements;

  Widget _page() {
    switch (current) {
      case ResidentNav.announcements:
        return const AnnouncementsPage();
      case ResidentNav.calendar:
        return const CalendarPage();
      case ResidentNav.inventory:
        return const InventoryPage();
      case ResidentNav.certificates:
        return const CertificatesPage();
      case ResidentNav.about:
        return const AboutPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 900;
      final compact = c.maxWidth < 600;

      return Scaffold(
        floatingActionButton: c.maxWidth >= 600
            ? FloatingActionButton.extended(
                onPressed: () => showChatAssistant(context),
                backgroundColor: green,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.chat_bubble_outline),
                label: const Text('Ask about certificates'),
              )
            : FloatingActionButton(
                onPressed: () => showChatAssistant(context),
                backgroundColor: green,
                foregroundColor: Colors.white,
                tooltip: 'Ask about certificates',
                child: const Icon(Icons.chat_bubble_outline),
              ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                backgroundColor: Colors.white,
                selectedIndex: current.index,
                onDestinationSelected: (i) =>
                    setState(() => current = ResidentNav.values[i]),
                destinations: [
                  for (final item in ResidentNav.values)
                    NavigationDestination(
                      icon: Icon(item.icon),
                      label: item.shortLabel,
                    ),
                ],
              ),
        body: Container(
          decoration: const BoxDecoration(gradient: residentGradient),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(compact ? 8 : 16),
              child: Row(
                children: [
                  if (wide) ...[
                    SizedBox(
                      width: 260,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: _Sidebar(
                          current: current,
                          onSelect: (i) => setState(() => current = i),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
                  Expanded(
                    child: Column(
                      children: [
                        if (!wide) const _PhoneTopBar(),
                        Expanded(child: _page()),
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

class _PhoneTopBar extends StatelessWidget {
  const _PhoneTopBar();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Row(
          children: [
            Seal(size: 36),
            SizedBox(width: 10),
            Text(
              'POBLACION II-B',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      );
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.current, required this.onSelect});
  final ResidentNav current;
  final ValueChanged<ResidentNav> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: panel,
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
                style: TextStyle(color: Colors.black54, letterSpacing: 0.5)),
          ),
          for (final item in ResidentNav.values)
            _NavTile(
              item: item,
              selected: item == current,
              onTap: () => onSelect(item),
            ),
          const Spacer(),
          const Text(
            'Residents Public Portal',
            style: TextStyle(color: Colors.black54, fontSize: 11),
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
  final ResidentNav item;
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
                color: selected ? navy : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 12),
            Icon(item.icon, color: navy, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(
                  color: navy,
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

// --- Shared Resident UI Widgets ---

class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final compact = isCompact(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(compact ? 20 : 28),
      ),
      child: Column(
        children: [
          Container(
            height: compact ? 56 : 68,
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 24),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: navy, width: 3)),
            ),
            child: Text(
              title.toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: navy,
                fontSize: compact ? 17 : 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(compact ? 12 : 20),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class Seal extends StatelessWidget {
  const Seal({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        'assets/images/pob2blogo.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => CircleAvatar(
          radius: size / 2,
          backgroundColor: navy,
          child: Icon(Icons.account_balance, size: size * 0.5, color: Colors.white),
        ),
      ),
    );
  }
}

class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.onChanged, this.hint = 'Search'});
  final ValueChanged<String> onChanged;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 72).clamp(160.0, 260.0);
    return SizedBox(
      width: width,
      child: TextField(
        onChanged: onChanged,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: Colors.white,
          hintText: hint,
          prefixIcon: const Icon(Icons.search, size: 18),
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
    );
  }
}

class CategoryDropdown extends StatelessWidget {
  const CategoryDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          items: [
            for (final i in items) DropdownMenuItem(value: i, child: Text(i)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(text, style: const TextStyle(color: Colors.black54)),
        ),
      );
}

class WhiteCard extends StatelessWidget {
  const WhiteCard({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }
}

class DataPage<T> extends StatefulWidget {
  const DataPage({super.key, required this.load, required this.builder});
  final Future<List<T>> Function() load;
  final Widget Function(BuildContext context, List<T> data) builder;

  @override
  State<DataPage<T>> createState() => _DataPageState<T>();
}

class _DataPageState<T> extends State<DataPage<T>> {
  late Future<List<T>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<T>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load this page.',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => setState(() => _future = widget.load()),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        return widget.builder(context, snap.data ?? <T>[]);
      },
    );
  }
}