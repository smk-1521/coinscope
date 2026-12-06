import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/view_status.dart';
import '../state/watchlist_provider.dart';
import '../widgets/coin_widgets.dart';
import '../widgets/state_views.dart';
import '../widgets/theme_toggle_button.dart';
import 'coin_detail_screen.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key, required this.onBrowseMarkets});

  /// Switches to the Markets tab (from the empty state).
  final VoidCallback onBrowseMarkets;

  @override
  Widget build(BuildContext context) {
    final watchlist = context.watch<WatchlistProvider>();
    final coins = watchlist.coins;

    final Widget body;
    if (watchlist.status == ViewStatus.initial || watchlist.status == ViewStatus.loading) {
      body = const LoadingView(message: 'Loading your watchlist…');
    } else if (watchlist.status == ViewStatus.error) {
      body = ErrorView(
        message: watchlist.errorMessage ?? 'Could not load your watchlist.',
        onRetry: watchlist.load,
      );
    } else if (coins.isEmpty) {
      body = EmptyView(
        icon: Icons.star_outline_rounded,
        title: 'Your watchlist is empty',
        message: 'Tap the star on any coin to keep an eye on it here.',
        action: FilledButton.tonalIcon(
          onPressed: onBrowseMarkets,
          icon: const Icon(Icons.trending_up_rounded),
          label: const Text('Browse markets'),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: watchlist.load,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: coins.length,
          separatorBuilder: (context, index) => const Divider(height: 1, indent: 76),
          itemBuilder: (context, index) {
            final coin = coins[index];
            return CoinTile(
              key: ValueKey(coin.id),
              coin: coin,
              onTap: () => openCoinDetail(context, coin),
            );
          },
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watchlist'),
        actions: const [ThemeToggleButton()],
      ),
      body: body,
    );
  }
}
