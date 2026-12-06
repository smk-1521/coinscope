import 'package:coinscope/app.dart';
import 'package:coinscope/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  testWidgets('ErrorView shows the message and calls onRetry', (tester) async {
    var retried = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorView(message: 'Server is down', onRetry: () => retried++),
        ),
      ),
    );

    expect(find.text('Server is down'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retried, 1);
  });

  testWidgets('Markets: list loads, search filters, star adds to watchlist', (
    tester,
  ) async {
    final repository = FakeCoinRepository();
    await tester.pumpWidget(CoinscopeApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Bitcoin'), findsOneWidget);
    expect(find.text('Dogecoin'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'doge');
    await tester.pump(const Duration(milliseconds: 350)); // debounce
    await tester.pump();

    expect(find.text('Bitcoin'), findsNothing);
    expect(find.text('Dogecoin'), findsOneWidget);

    await tester.tap(find.byTooltip('Add to watchlist'));
    await tester.pumpAndSettle();

    expect(repository.watchlistIds, ['dogecoin']);
    expect(find.byTooltip('Remove from watchlist'), findsOneWidget);
  });

  testWidgets('Markets: error state with a working Retry', (tester) async {
    final repository = FakeCoinRepository()..failMarkets = true;
    await tester.pumpWidget(CoinscopeApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Server is down'), findsOneWidget);

    repository.failMarkets = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Bitcoin'), findsOneWidget);
  });
}
