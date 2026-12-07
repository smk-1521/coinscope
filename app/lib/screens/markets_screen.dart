import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/view_status.dart';
import '../state/markets_provider.dart';
import '../widgets/coin_widgets.dart';
import '../widgets/state_views.dart';
import '../widgets/theme_toggle_button.dart';
import 'coin_detail_screen.dart';

class MarketsScreen extends StatefulWidget {
  const MarketsScreen({super.key});

  @override
  State<MarketsScreen> createState() => _MarketsScreenState();
}

class _MarketsScreenState extends State<MarketsScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Wait until the user pauses typing before filtering.
  void _onSearchChanged(String value) {
    setState(() {}); // shows/hides the clear button
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) context.read<MarketsProvider>().setQuery(value);
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<MarketsProvider>().setQuery('');
  }

  Future<void> _refresh() async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<MarketsProvider>().refresh();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final markets = context.watch<MarketsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Markets'),
        actions: const [ThemeToggleButton()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                hintText: 'Search by name or symbol',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: _clearSearch,
                      ),
              ),
            ),
          ),
          _FilterBar(markets: markets),
          Expanded(child: _buildBody(markets)),
        ],
      ),
    );
  }

  Widget _buildBody(MarketsProvider markets) {
    return switch (markets.status) {
      ViewStatus.initial ||
      ViewStatus.loading => const LoadingView(
        message: 'Loading markets…\nThe first load can take up to a minute.',
      ),
      ViewStatus.error => ErrorView(
        message: markets.errorMessage ?? 'Could not load markets.',
        onRetry: markets.load,
      ),
      ViewStatus.empty => RefreshIndicator(
        onRefresh: _refresh,
        child: const _ScrollableMessage(
          child: EmptyView(
            icon: Icons.inbox_outlined,
            title: 'No coins available',
            message: 'Pull down to try again.',
          ),
        ),
      ),
      ViewStatus.success => _buildList(markets),
    };
  }

  Widget _buildList(MarketsProvider markets) {
    final coins = markets.visibleCoins;
    final Widget list;
    if (coins.isEmpty) {
      list = _ScrollableMessage(
        child: EmptyView(
          icon: Icons.search_off_rounded,
          title: 'No matching coins',
          message: markets.query.isEmpty
              ? 'No coins fit the "${markets.filter.label}" filter right now.'
              : 'Nothing matches "${markets.query}". Try another name or symbol.',
        ),
      );
    } else {
      list = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: coins.length,
        separatorBuilder: (context, index) =>
            const Divider(height: 1, indent: 76),
        itemBuilder: (context, index) {
          final coin = coins[index];
          return CoinTile(
            key: ValueKey(coin.id),
            coin: coin,
            onTap: () => openCoinDetail(context, coin),
          );
        },
      );
    }
    return Column(
      children: [
        SourceBanner(source: markets.source),
        Expanded(child: RefreshIndicator(onRefresh: _refresh, child: list)),
      ],
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.markets});

  final MarketsProvider markets;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Expanded(
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final filter in MarketFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter.label),
                      selected: markets.filter == filter,
                      onSelected: (_) => markets.setFilter(filter),
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<MarketSort>(
            tooltip: 'Sort',
            onSelected: markets.setSort,
            itemBuilder: (context) => [
              for (final sort in MarketSort.values)
                CheckedPopupMenuItem<MarketSort>(
                  value: sort,
                  checked: markets.sort == sort,
                  child: Text(sort.label),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sort_rounded, size: 20),
                  const SizedBox(width: 4),
                  Text(markets.sort.label),
                  Icon(
                    markets.descending
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lets an empty/no-results message still be pulled down to refresh.
class _ScrollableMessage extends StatelessWidget {
  const _ScrollableMessage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }
}
