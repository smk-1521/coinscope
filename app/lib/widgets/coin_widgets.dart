import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../data/models/coin.dart';
import '../state/watchlist_provider.dart';

/// Coin logo, with the first letter as a fallback if the image fails.
class CoinAvatar extends StatelessWidget {
  const CoinAvatar({super.key, required this.imageUrl, required this.symbol, this.size = 36});

  final String? imageUrl;
  final String symbol;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = CircleAvatar(
      radius: size / 2,
      backgroundColor: scheme.primaryContainer,
      child: Text(
        symbol.isEmpty ? '?' : symbol.substring(0, 1),
        style: TextStyle(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w600,
          fontSize: size * 0.4,
        ),
      ),
    );
    final url = imageUrl;
    if (url == null || url.isEmpty) return fallback;
    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (context, url) => SizedBox(width: size, height: size),
        errorWidget: (context, url, error) => fallback,
      ),
    );
  }
}

/// "+2.71%" in green or "-3.18%" in red.
class ChangeBadge extends StatelessWidget {
  const ChangeBadge({super.key, required this.change, this.filled = false});

  final double? change;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    // A change that rounds to 0.00% is shown grey with no arrow.
    final value = Formatters.isFlatPercent(change) ? 0.0 : change;
    final color = AppColors.forChange(context, value);
    final icon = value == null || value == 0
        ? null
        : (value > 0 ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded);
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) Icon(icon, color: color, size: 20),
        Text(
          Formatters.percent(value?.abs(), showSign: false),
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
    if (!filled) return label;
    return Container(
      padding: const EdgeInsets.only(left: 2, right: 8, top: 2, bottom: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: label,
    );
  }
}

/// Star button that reads and updates the shared watchlist.
class StarButton extends StatelessWidget {
  const StarButton({super.key, required this.coin});

  final Coin coin;

  @override
  Widget build(BuildContext context) {
    final watchlist = context.watch<WatchlistProvider>();
    final watched = watchlist.isWatched(coin.id);
    return IconButton(
      tooltip: watched ? 'Remove from watchlist' : 'Add to watchlist',
      icon: Icon(
        watched ? Icons.star_rounded : Icons.star_outline_rounded,
        color: watched ? Colors.amber.shade600 : null,
      ),
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        final error = await watchlist.toggle(coin);
        if (error != null) {
          messenger.showSnackBar(SnackBar(content: Text(error)));
        }
      },
    );
  }
}

/// One row in the Markets and Watchlist lists.
class CoinTile extends StatelessWidget {
  const CoinTile({super.key, required this.coin, required this.onTap});

  final Coin coin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 4, 10),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                coin.marketCapRank?.toString() ?? '',
                style: theme.textTheme.bodySmall?.copyWith(color: muted),
              ),
            ),
            CoinAvatar(imageUrl: coin.image, symbol: coin.symbol),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    coin.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${coin.symbol} · ${Formatters.compactUsd(coin.marketCap)}',
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.price(coin.currentPrice),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                ChangeBadge(change: coin.priceChangePercentage24h),
              ],
            ),
            StarButton(coin: coin),
          ],
        ),
      ),
    );
  }
}
