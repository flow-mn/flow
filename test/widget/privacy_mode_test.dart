import "dart:async";

import "package:fl_chart/fl_chart.dart";
import "package:flow/data/actionable_nofications/actionable_notification.dart";
import "package:flow/data/budget_progress.dart";
import "package:flow/data/flow_icon.dart";
import "package:flow/data/money.dart";
import "package:flow/entity/account.dart";
import "package:flow/entity/budget.dart";
import "package:flow/entity/transaction.dart";
import "package:flow/l10n/flow_localizations.dart";
import "package:flow/objectbox.dart";
import "package:flow/prefs/transitive.dart";
import "package:flow/routes/budget_page.dart";
import "package:flow/routes/preferences/money_formatting_preferences_page.dart";
import "package:flow/routes/stats/spending_map_page.dart";
import "package:flow/widgets/analytics/spending_heatmap.dart";
import "package:flow/widgets/budgets/budget_insight_row.dart";
import "package:flow/widgets/category/transactions_info.dart";
import "package:flow/widgets/flow_card.dart";
import "package:flow/widgets/home/stats/bento/worth_knowing_card.dart";
import "package:flow/widgets/insights/insight_evidence_sheet.dart";
import "package:flow/widgets/insights/worth_knowing_row.dart";
import "package:flow/widgets/internal_notifications/budget_alert_notification.dart";
import "package:flow/widgets/stats/net_worth/net_worth_chart.dart";
import "package:flow/widgets/stats/net_worth/net_worth_sample.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:intl/intl.dart";
import "package:material_symbols_icons_flow/symbols.dart";
import "package:moment_dart/moment_dart.dart";
import "package:uuid/uuid.dart";

import "../database_test.dart" show objectboxTestRootDir;
import "../objectbox_erase.dart";
import "flow_test_app.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final MonthTimeRange june = MonthTimeRange(2026, 6);
  final Account account = Account(name: "Main", currency: "USD", iconCode: "");

  BudgetProgress progressOf({required double spent, int day = 21}) =>
      BudgetProgress(
        budget: Budget(
          id: 1,
          name: "Eating out",
          amount: 400.0,
          currency: "USD",
          range: june.toString(),
        ),
        range: june,
        spent: Money(spent, "USD"),
        pendingSpent: Money(0.0, "USD"),
        limit: Money(400.0, "USD"),
        asOf: DateTime(2026, 6, day),
      );

  setUpAll(() async {
    await FlowLocalizations(const Locale("en")).load();
    await ObjectBox.initialize(
      customDirectory: objectboxTestRootDir().path,
      subdirectory: "privacy_mode",
    );
    await initializeTestPreferences();

    ObjectBox().box<Account>().put(account);
  });

  setUp(() => TransitiveLocalPreferences().sessionPrivacyMode.set(false));

  tearDownAll(() async {
    await testCleanupObject(
      instance: ObjectBox(),
      directory: ObjectBox.appDataDirectory,
    );
  });

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    flowTestApp(
      accounts: const [],
      categories: const [],
      routes: [
        GoRoute(
          path: "/",
          builder: (context, state) => Scaffold(body: child),
        ),
      ],
    ),
  );

  Future<void> hideAmounts(WidgetTester tester) async {
    await TransitiveLocalPreferences().sessionPrivacyMode.set(true);
    await tester.pump();
  }

  List<String?> tooltips(WidgetTester tester) => tester
      .widgetList<Tooltip>(find.byType(Tooltip))
      .map((tooltip) => tooltip.message)
      .toList();

  testWidgets("income and expense cards", (tester) async {
    await pump(
      tester,
      Column(
        children: [
          FlowCard(flow: Money(1850.0, "USD"), type: .income),
          FlowCard(
            flow: Money(-49.9, "USD"),
            type: .expense,
            approximate: true,
          ),
        ],
      ),
    );

    expect(find.text(r"$1,850.00"), findsOne);
    expect(find.text(r"~$49.90"), findsOne);

    await hideAmounts(tester);

    expect(find.text(r"$*,***.**"), findsOne);
    expect(find.text(r"~$**.**"), findsOne);
  });

  testWidgets("category header", (tester) async {
    await pump(
      tester,
      TransactionsInfo(
        count: 7,
        flow: Money(-671.48, "USD"),
        icon: FlowIconData.icon(Symbols.restaurant_rounded),
      ),
    );

    expect(find.text(r"-$671.48"), findsOne);

    await hideAmounts(tester);

    expect(find.text(r"-$***.**"), findsOne);
    expect(find.text("7 transactions"), findsOne);
  });

  testWidgets("budget recommendations", (tester) async {
    final Map<BudgetInsightType, BudgetProgress> progresses = {
      .over: progressOf(spent: 853.94),
      .nearingLimit: progressOf(spent: 390.0),
      .overpacing: progressOf(spent: 300.0, day: 16),
      .onTrack: progressOf(spent: 280.0),
      .underspending: progressOf(spent: 40.0),
    };

    for (final MapEntry(key: insight, value: progress) in progresses.entries) {
      expect(progress.primaryInsight, insight);
    }

    await pump(
      tester,
      Column(
        children: [
          for (final BudgetProgress progress in progresses.values)
            BudgetInsightRow(progress: progress),
        ],
      ),
    );

    expect(find.textContaining(r"$453.94"), findsOne);
    expect(find.textContaining(r"$"), findsExactly(4));

    await hideAmounts(tester);

    expect(find.textContaining(r"$***.**"), findsExactly(4));
    expect(find.textContaining(RegExp(r"\$\d")), findsNothing);
    expect(find.textContaining("98%"), findsOne);
  });

  testWidgets("budget alert on the home tab", (tester) async {
    for (final (double spent, String visible) in [
      (853.94, r"$453.94"),
      (390.0, r"$10.00"),
    ]) {
      await TransitiveLocalPreferences().sessionPrivacyMode.set(false);
      await pump(
        tester,
        BudgetAlertNotification(
          notification: BudgetAlert(payload: progressOf(spent: spent)),
        ),
      );

      expect(find.textContaining(visible), findsOne);

      await hideAmounts(tester);

      expect(find.textContaining(RegExp(r"\$\*+\.\*\*")), findsOne);
      expect(find.textContaining(RegExp(r"\$\d")), findsNothing);
    }
  });

  testWidgets("net worth chart tooltip", (tester) async {
    await pump(
      tester,
      NetWorthChart(
        samples: [
          NetWorthSample(DateTime(2026, 6), 5000.0),
          NetWorthSample(DateTime(2026, 7), 4730.0),
        ],
        unit: .month,
        primaryCurrency: "USD",
      ),
    );

    String? tooltip() {
      final LineChartData data = tester
          .widget<LineChart>(find.byType(LineChart))
          .data;
      final LineChartBarData bar = data.lineBarsData.single;

      return data.lineTouchData.touchTooltipData
          .getTooltipItems([LineBarSpot(bar, 0, bar.spots.last)])
          .single
          ?.text;
    }

    expect(tooltip(), "Jul 2026\n\$4.73K");

    await hideAmounts(tester);

    expect(tooltip(), "Jul 2026\n\$*.**K");
  });

  testWidgets("spending calendar tooltips", (tester) async {
    await pump(
      tester,
      SpendingHeatmap(
        dailyExpense: {DateTime(2026, 12, 8): 196.49},
        from: DateTime(2026, 12, 7),
        to: DateTime(2026, 12, 9),
        currency: "USD",
      ),
    );

    expect(tooltips(tester), contains(r"Tuesday, Dec 8: $196.49"));

    await hideAmounts(tester);

    expect(tooltips(tester), contains(r"Tuesday, Dec 8: $***.**"));
    expect(tooltips(tester), isNot(contains(matches(RegExp(r"\$\d")))));
  });

  testWidgets("spending map tooltips", (tester) async {
    // Never answers, so that the map's tile cache doesn't start
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel("plugins.flutter.io/path_provider"),
      (_) => Completer<Object?>().future,
    );

    ObjectBox().box<Transaction>().put(
      Transaction(
        uuid: const Uuid().v4(),
        amount: -420.0,
        currency: "USD",
        transactionDate: DateTime.now(),
        location: [45.46, 9.19],
      )..setAccount(account),
    );

    await tester.runAsync(() async {
      await pump(tester, const SpendingMapPage());
      for (int i = 0; i < 50 && tooltips(tester).isEmpty; i++) {
        await Future.delayed(const Duration(milliseconds: 20));
        await tester.pump();
      }
    });

    expect(tooltips(tester), contains(r"$420.00"));

    await hideAmounts(tester);

    expect(tooltips(tester), contains(r"$***.**"));
    expect(tooltips(tester), isNot(contains(r"$420.00")));
  });

  testWidgets("an open insight", (tester) async {
    ObjectBox().box<Transaction>().putMany([
      for (int month = 4; month <= 10; month++)
        for (int day = 1; day <= 12; day++)
          Transaction(
            uuid: const Uuid().v4(),
            title: "Purchase $month-$day",
            amount: month == 10 ? -200.0 : -100.0,
            currency: "USD",
            transactionDate: DateTime(2026, month, day, 12),
          )..setAccount(account),
    ]);

    await tester.runAsync(() async {
      await pump(tester, WorthKnowingCard(range: MonthTimeRange(2026, 10)));
      for (int i = 0; i < 100; i++) {
        await Future.delayed(const Duration(milliseconds: 20));
        await tester.pump();
        if (find.byType(WorthKnowingRow).evaluate().isNotEmpty) break;
      }
    });
    await tester.tap(find.byType(WorthKnowingRow).first);
    await tester.pumpAndSettle();

    final Finder amounts = find.descendant(
      of: find.byType(InsightEvidenceSheet),
      matching: find.textContaining(RegExp(r"\$\d"), findRichText: true),
    );

    expect(amounts, findsAtLeast(2));

    await hideAmounts(tester);

    expect(amounts, findsNothing);
  });

  testWidgets("Persian digits", (tester) async {
    Intl.defaultLocale = "fa_IR";
    addTearDown(() => Intl.defaultLocale = null);

    await pump(tester, FlowCard(flow: Money(1850.0, "USD"), type: .income));

    expect(find.textContaining("۱٬۸۵۰"), findsOne);

    await hideAmounts(tester);

    expect(find.textContaining("*٬***"), findsOne);
    expect(find.textContaining(RegExp("[۰-۹]")), findsNothing);
  });

  testWidgets("amounts being typed in stay visible", (tester) async {
    final int id = ObjectBox().box<Budget>().put(
      Budget(
        name: "Eating out",
        amount: 400.0,
        currency: "USD",
        range: MonthTimeRange.fromDateTime(DateTime.now()).toString(),
      ),
    );

    await pump(tester, BudgetPage(budgetId: id));
    await hideAmounts(tester);

    expect(find.text(r"$400.00"), findsOne);
  });

  testWidgets("the money formatting sample stays visible", (tester) async {
    await pump(tester, const MoneyFormattingPreferencesPage());
    await hideAmounts(tester);

    expect(find.textContaining("12.3"), findsOne);
  });
}
