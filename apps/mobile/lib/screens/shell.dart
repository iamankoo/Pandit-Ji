import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/i18n.dart';
import '../ui/widgets.dart';
import 'chat.dart';
import 'compatibility.dart';
import 'dasha.dart';
import 'home.dart';
import 'kundli.dart';
import 'life.dart';
import 'misc.dart';
import 'muhurta.dart';
import 'numerology.dart';
import 'onboarding.dart';
import 'panchang.dart';
import 'profiles.dart';
import 'reports.dart';
import 'transits.dart';

/// Every destination by its deep-link name. The first four are tabs.
final Map<String, (IconData, Widget Function())> destinations = {
  'home': (Icons.home_outlined, () => const HomeScreen()),
  'kundli': (Icons.grid_view_outlined, () => const KundliScreen()),
  'chat': (Icons.chat_bubble_outline, () => const ChatScreen()),
  'panchang': (Icons.calendar_today_outlined, () => const PanchangScreen()),
  'dasha': (Icons.timelapse_outlined, () => const DashaScreen()),
  'transits': (Icons.public_outlined, () => const TransitsScreen()),
  'timeline': (Icons.timeline, () => const TimelineScreen()),
  'life': (Icons.category_outlined, () => const LifeScreen()),
  'compatibility': (Icons.favorite_border, () => const CompatibilityScreen()),
  'muhurta': (Icons.event_available_outlined, () => const MuhurtaScreen()),
  'reports': (Icons.description_outlined, () => const ReportsScreen()),
  'numerology': (Icons.tag, () => const NumerologyScreen()),
  'remedies': (Icons.spa_outlined, () => const RemediesScreen()),
  'profiles': (Icons.people_outline, () => const ProfilesScreen()),
  'memory': (Icons.bookmark_border, () => const MemoryScreen()),
  'notifications': (
    Icons.notifications_none,
    () => const NotificationsScreen(),
  ),
  'account': (Icons.settings_outlined, () => const AccountScreen()),
};

const _tabs = ['home', 'kundli', 'chat', 'panchang'];

/// Opens a destination: a tab switches, anything else is pushed with its own back button.
void openDestination(BuildContext context, String name) {
  final shell = context.findAncestorStateOfType<_AppShellState>();
  if (shell != null && _tabs.contains(name)) {
    shell.show(_tabs.indexOf(name));
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      settings: RouteSettings(name: '/$name'),
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text(context.strings.t('nav.$name'))),
        body: destinations[name]!.$2(),
      ),
    ),
  );
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.link});

  final String? link;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void show(int index) => setState(() => _index = index);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final name = widget.link?.replaceAll(RegExp(r'^/+|/+$'), '') ?? '';
      if (context.app.profiles.isEmpty) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const OnboardingScreen()),
        );
      } else if (destinations.containsKey(name) && name != 'home') {
        openDestination(context, name);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final title = switch (_index) {
      0 => '',
      4 => strings.t('nav.more'),
      _ => strings.t('nav.${_tabs[_index]}'),
    };
    final body = _index == _tabs.length
        ? const _More()
        : destinations[_tabs[_index]]!.$2();
    final items = [
      // The chat tab has a shorter label so that it fits on one line.
      for (final name in _tabs)
        (
          destinations[name]!.$1,
          strings.t(name == 'chat' ? 'dash.ask' : 'nav.$name'),
        ),
      (Icons.menu, strings.t('nav.more')),
    ];
    return Scaffold(
      // The home screen carries its own heading.
      appBar: _index == 0 ? null : AppBar(title: Text(title)),
      body: wide
          ? Row(
              children: [
                SafeArea(
                  child: NavigationRail(
                    selectedIndex: _index,
                    onDestinationSelected: show,
                    labelType: NavigationRailLabelType.all,
                    scrollable: true,
                    destinations: [
                      for (final (icon, label) in items)
                        NavigationRailDestination(
                          icon: Icon(icon),
                          label: Text(label),
                        ),
                    ],
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: show,
              destinations: [
                for (final (icon, label) in items)
                  NavigationDestination(icon: Icon(icon), label: label),
              ],
            ),
    );
  }
}

class _More extends StatelessWidget {
  const _More();

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return AppPage(
      children: [
        for (final entry in destinations.entries.skip(_tabs.length))
          ListTile(
            leading: Icon(entry.value.$1),
            title: Text(strings.t('nav.${entry.key}')),
            onTap: () => openDestination(context, entry.key),
          ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout),
          title: Text(strings.t('auth.signOut')),
          onTap: context.app.signOut,
        ),
      ],
    );
  }
}
