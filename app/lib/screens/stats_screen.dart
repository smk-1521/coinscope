import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/formatters.dart';
import '../core/view_status.dart';
import '../data/models/global_stats.dart';
import '../state/global_stats_provider.dart';
import '../widgets/coin_widgets.dart';
import '../widgets/state_views.dart';
import '../widgets/theme_toggle_button.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GlobalStatsProvider>();
    final stats = provider.stats;

    final Widget body;
    if (stats != null) {
      body = RefreshIndicator(
        onRefresh: () async {
          final messenger = ScaffoldMessenger.of(context);
          await provider.load();
          final error = provider.errorMessage;
          if (error != null) {
            messenger.showSnackBar(SnackBar(content: Text(error)));
          }
        },
        child: _StatsList(stats: stats, source: provider.source),
      );
    } else if (provider.status == ViewStatus.error) {
      body = ErrorView(
        message: provider.errorMessage ?? 'Could not load market stats.',
        onRetry: provider.load,
      );
    } else {
      body = const LoadingView(message: 'Loading market stats…');
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market stats'),
        actions: const [ThemeToggleButton()],
      ),
      body: body,
    );
  }
}

class _StatsList extends StatelessWidget {
  const _StatsList({required this.stats, required this.source});

  final GlobalStats stats;
  final DataSource source;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SourceBanner(source: source),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                color: theme.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total market cap',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        Formatters.compactUsd(stats.totalMarketCap),
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ChangeBadge(
                            change: stats.marketCapChangePercentage24h,
                            filled: true,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'in the last 24h',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _InfoCard(
                icon: Icons.swap_vert_rounded,
                label: '24h trading volume',
                value: Formatters.compactUsd(stats.totalVolume),
              ),
              const SizedBox(height: 12),
              _DominanceCard(stats: stats),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _InfoCard(
                      icon: Icons.toll_rounded,
                      label: 'Active coins',
                      value: Formatters.grouped(stats.activeCryptocurrencies),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InfoCard(
                      icon: Icons.storefront_rounded,
                      label: 'Exchanges',
                      value: Formatters.grouped(stats.markets),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DominanceCard extends StatelessWidget {
  const _DominanceCard({required this.stats});

  final GlobalStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final btc = stats.btcDominance ?? 0;
    final eth = stats.ethDominance ?? 0;
    final others = (100 - btc - eth).clamp(0, 100).toDouble();

    Widget legend(Color color, String label, double value) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text('$label ${Formatters.percent(value, showSign: false)}'),
      ],
    );

    // Expanded needs a flex of at least 1.
    int flexFor(double percent) => math.max(1, (percent * 100).round());

    const btcColor = Color(0xFFF7931A);
    const ethColor = Color(0xFF627EEA);
    final otherColor = theme.colorScheme.outlineVariant;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Market dominance', style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 12,
                child: Row(
                  children: [
                    if (btc > 0) Expanded(flex: flexFor(btc), child: Container(color: btcColor)),
                    if (eth > 0) Expanded(flex: flexFor(eth), child: Container(color: ethColor)),
                    if (others > 0) Expanded(flex: flexFor(others), child: Container(color: otherColor)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                legend(btcColor, 'BTC', btc),
                legend(ethColor, 'ETH', eth),
                legend(otherColor, 'Others', others),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
