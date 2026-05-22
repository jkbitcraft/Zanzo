// Bottom tabs (or side rail on wide screens): map, my notes, create, settings.

import 'package:flutter/material.dart';

import '../../shared/connectivity/connectivity_sync_scope.dart';
import '../create/create_note_screen.dart';
import '../home/home_screen.dart';
import '../mynotes/my_notes_screen.dart';
import '../settings/settings_screen.dart';

class NavShell extends StatefulWidget {
  const NavShell({super.key});

  @override
  State<NavShell> createState() => _NavShellState();
}

class _NavShellState extends State<NavShell> {
  static const double _wideBreakpoint = 600;
  static const double _maxShellWidth = 1200;

  int _index = 0;

  final _screens = const <Widget>[
    HomeScreen(),
    MyNotesScreen(),
    CreateNoteScreen(),
    SettingsScreen(),
  ];

  static const _tabs = <_NavTab>[
    _NavTab(
      icon: Icons.map_outlined,
      selectedIcon: Icons.map,
      label: 'Map',
    ),
    _NavTab(
      icon: Icons.bookmark_border,
      selectedIcon: Icons.bookmark,
      label: 'My notes',
    ),
    _NavTab(
      icon: Icons.add_circle_outline,
      selectedIcon: Icons.add_circle,
      label: 'Create',
    ),
    _NavTab(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      label: 'Settings',
    ),
  ];

  void _onDestinationSelected(int index) {
    setState(() => _index = index);
  }

  Widget _tabBody() {
    return IndexedStack(
      index: _index,
      children: _screens,
    );
  }

  // Layout for a narrow phone: tabs along the bottom.
  Widget _narrowShell() {
    return Scaffold(
      body: _tabBody(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onDestinationSelected,
        destinations: [
          for (final tab in _tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.label,
            ),
        ],
      ),
    );
  }

  // Layout for a wide window: tabs on the left, content centred up to 1200px.
  Widget _wideShell(ColorScheme scheme) {
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: _onDestinationSelected,
            labelType: NavigationRailLabelType.all,
            backgroundColor: scheme.surface,
            indicatorColor: scheme.primaryContainer,
            destinations: [
              for (final tab in _tabs)
                NavigationRailDestination(
                  icon: Icon(tab.icon),
                  selectedIcon: Icon(tab.selectedIcon),
                  label: Text(tab.label),
                ),
            ],
          ),
          VerticalDivider(
            width: 1,
            thickness: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
          Expanded(child: _tabBody()),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ConnectivitySyncScope(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > _wideBreakpoint;
          final shell = wide ? _wideShell(scheme) : _narrowShell();

          if (constraints.maxWidth <= _maxShellWidth) {
            return shell;
          }

          // On a very wide window, fill the side areas with the app background colour.
          return ColoredBox(
            color: theme.scaffoldBackgroundColor,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxShellWidth),
                child: shell,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NavTab {
  const _NavTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}
