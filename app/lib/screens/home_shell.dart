import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/global_stats_provider.dart';
import '../state/watchlist_provider.dart';
import 'markets_screen.dart';
import 'stats_screen.dart';
import 'watchlist_screen.dart';

/// Bottom navigation with three tabs. IndexedStack keeps each tab's scroll
/// position and search text when switching.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _marketsTab = 0;
  static const _statsTab = 1;
  static const _watchlistTab = 2;

  int _index = _marketsTab;

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
    // Refresh prices quietly when coming back to these tabs.
    if (index == _watchlistTab) context.read<WatchlistProvider>().load();
    if (index == _statsTab) context.read<GlobalStatsProvider>().load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const MarketsScreen(),
          const StatsScreen(),
          WatchlistScreen(onBrowseMarkets: () => _select(_marketsTab)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.show_chart_rounded),
            label: 'Markets',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Stats',
          ),
          NavigationDestination(
            icon: Icon(Icons.star_outline_rounded),
            selectedIcon: Icon(Icons.star_rounded),
            label: 'Watchlist',
          ),
        ],
      ),
    );
  }
}
