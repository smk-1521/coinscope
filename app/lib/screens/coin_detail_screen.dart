import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../core/view_status.dart';
import '../data/coin_repository.dart';
import '../data/models/coin.dart';
import '../data/models/coin_detail.dart';
import '../data/models/price_point.dart';
import '../state/coin_detail_provider.dart';
import '../widgets/coin_widgets.dart';
import '../widgets/price_chart.dart';
import '../widgets/state_views.dart';

/// Opens the detail screen with its own provider, which is disposed when the
/// screen closes.
Future<void> openCoinDetail(BuildContext context, Coin coin) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChangeNotifierProvider(
        create: (ctx) =>
            CoinDetailProvider(ctx.read<CoinRepository>(), coin.id)..load(),
        child: CoinDetailScreen(coin: coin),
      ),
    ),
  );
}

class CoinDetailScreen extends StatelessWidget {
  const CoinDetailScreen({super.key, required this.coin});

  /// The list row we came from: lets the app bar show the name immediately.
  final Coin coin;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CoinDetailProvider>();
    final detail = provider.detail;

    return Scaffold(
      appBar: AppBar(
        title: Text(detail?.name ?? coin.name),
        actions: [StarButton(coin: detail?.toCoin() ?? coin)],
      ),
      body: _buildBody(context, provider, detail),
    );
  }

  Widget _buildBody(
    BuildContext context,
    CoinDetailProvider provider,
    CoinDetail? detail,
  ) {
    if (detail == null) {
      if (provider.detailStatus == ViewStatus.error) {
        return ErrorView(
          message: provider.detailError ?? 'Could not load this coin.',
          onRetry: provider.load,
        );
      }
      return const LoadingView();
    }

    return RefreshIndicator(
      onRefresh: provider.load,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          SourceBanner(source: provider.source),
          _Header(detail: detail),
          const SizedBox(height: 8),
          _ChartSection(provider: provider),
          const SizedBox(height: 24),
          _StatsGrid(detail: detail),
          if (detail.description.isNotEmpty) _About(detail: detail),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.detail});

  final CoinDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final change = detail.priceChange24h;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CoinAvatar(imageUrl: detail.image, symbol: detail.symbol, size: 32),
              const SizedBox(width: 10),
              Text(detail.symbol, style: theme.textTheme.titleMedium),
              if (detail.marketCapRank != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Rank #${detail.marketCapRank}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(
            Formatters.price(detail.currentPrice),
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              ChangeBadge(change: detail.priceChangePercentage24h, filled: true),
              const SizedBox(width: 8),
              if (change != null)
                Text(
                  '${change >= 0 ? '+' : '-'}${Formatters.price(change.abs())} today',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.forChange(context, change),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartSection extends StatelessWidget {
  const _ChartSection({required this.provider});

  final CoinDetailProvider provider;

  @override
  Widget build(BuildContext context) {
    final Widget chart = switch (provider.chartStatus) {
      ViewStatus.initial || ViewStatus.loading => const Center(
        child: CircularProgressIndicator(),
      ),
      ViewStatus.error => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              provider.chartError ?? 'Could not load the chart.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: provider.retryChart,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
      ViewStatus.empty => const Center(
        child: Text('No price history for this range.'),
      ),
      ViewStatus.success => PriceChart(
        points: provider.points,
        range: provider.range,
      ),
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 16, 0),
          child: SizedBox(height: 220, child: chart),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<ChartRange>(
              showSelectedIcon: false,
              segments: [
                for (final range in ChartRange.values)
                  ButtonSegment<ChartRange>(
                    value: range,
                    label: Text(range.label),
                  ),
              ],
              selected: {provider.range},
              onSelectionChanged: (selection) =>
                  provider.selectRange(selection.first),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.detail});

  final CoinDetail detail;

  @override
  Widget build(BuildContext context) {
    final stats = <(String, String)>[
      ('Market cap', Formatters.compactUsd(detail.marketCap)),
      ('Volume (24h)', Formatters.compactUsd(detail.totalVolume)),
      ('24h high', Formatters.price(detail.high24h)),
      ('24h low', Formatters.price(detail.low24h)),
      ('Circulating supply', Formatters.compactNumber(detail.circulatingSupply)),
      ('Total supply', Formatters.compactNumber(detail.totalSupply)),
      ('Max supply', detail.maxSupply == null ? '∞' : Formatters.compactNumber(detail.maxSupply)),
      ('All-time high', Formatters.price(detail.ath)),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Statistics', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          for (var i = 0; i < stats.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(child: _StatTile(label: stats[i].$1, value: stats[i].$2)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: i + 1 < stats.length
                        ? _StatTile(label: stats[i + 1].$1, value: stats[i + 1].$2)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _About extends StatefulWidget {
  const _About({required this.detail});

  final CoinDetail detail;

  @override
  State<_About> createState() => _AboutState();
}

class _AboutState extends State<_About> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = widget.detail.description;
    final isLong = text.length > 280;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('About ${widget.detail.name}', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            text,
            maxLines: _expanded ? null : 5,
            overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
          if (isLong)
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(_expanded ? 'Show less' : 'Read more'),
            ),
        ],
      ),
    );
  }
}
