import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'data/api_client.dart';
import 'data/coin_repository.dart';
import 'screens/home_shell.dart';
import 'state/global_stats_provider.dart';
import 'state/markets_provider.dart';
import 'state/theme_provider.dart';
import 'state/watchlist_provider.dart';

/// Wires the layers together:
///   screens -> providers (state) -> CoinRepository -> ApiClient (Dio) -> backend
class CoinscopeApp extends StatelessWidget {
  const CoinscopeApp({super.key, this.repository, this.deviceId});

  /// Tests can pass a fake repository; the real app uses the backend.
  final CoinRepository? repository;

  /// Sent to the backend so each install has its own watchlist.
  final String? deviceId;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<CoinRepository>(
          create: (_) =>
              repository ?? ApiCoinRepository(ApiClient(deviceId: deviceId)),
        ),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(
          create: (ctx) => MarketsProvider(ctx.read<CoinRepository>())..load(),
        ),
        ChangeNotifierProvider(
          create: (ctx) => WatchlistProvider(ctx.read<CoinRepository>())..load(),
        ),
        ChangeNotifierProvider(
          create: (ctx) => GlobalStatsProvider(ctx.read<CoinRepository>())..load(),
        ),
      ],
      child: Builder(
        builder: (context) => MaterialApp(
          title: 'Coinscope',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: context.watch<ThemeProvider>().mode,
          home: const HomeShell(),
        ),
      ),
    );
  }
}
