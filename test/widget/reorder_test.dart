import "package:flow/data/flow_icon.dart";
import "package:flow/entity/account.dart";
import "package:flow/entity/user_preferences/transaction_entry_flow.dart";
import "package:flow/l10n/flow_localizations.dart";
import "package:flow/objectbox.dart";
import "package:flow/routes/home/accounts_tab.dart";
import "package:flow/routes/preferences/transaction_entry_flow_preferences_page.dart";
import "package:flow/services/user_preferences.dart";
import "package:flow/widgets/account_card.dart";
import "package:flutter/gestures.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_symbols_icons_flow/symbols.dart";

import "../database_test.dart" show objectboxTestRootDir;
import "../objectbox_erase.dart";
import "flow_test_app.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await FlowLocalizations(const Locale("en")).load();
    await ObjectBox.initialize(
      customDirectory: objectboxTestRootDir().path,
      subdirectory: "reorder",
    );
    await initializeTestPreferences();
  });

  tearDownAll(() async {
    await testCleanupObject(
      instance: ObjectBox(),
      directory: ObjectBox.appDataDirectory,
    );
  });

  Future<void> open(
    WidgetTester tester,
    Widget page, {
    List<Account> accounts = const [],
  }) async {
    tester.view
      ..physicalSize = const Size(800.0, 2000.0)
      ..devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      flowTestApp(
        accounts: accounts,
        categories: const [],
        routes: [GoRoute(path: "/", builder: (context, state) => page)],
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> dragOnePlaceDown(
    WidgetTester tester,
    Finder item,
    Finder next,
  ) async {
    final double distance =
        tester.getCenter(next).dy - tester.getCenter(item).dy;

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(item),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await gesture.moveBy(Offset(0.0, distance / 2));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.moveBy(Offset(0.0, distance / 2));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets("a transaction entry step moves one place down", (tester) async {
    UserPreferencesService().transactionEntryFlow =
        const TransactionEntryFlow.defaults();
    await open(tester, const TransactionEntryFlowPreferencesPage());

    await dragOnePlaceDown(
      tester,
      find.byKey(ValueKey(TransactionEntryAction.selectAccount.value)),
      find.byKey(
        ValueKey(TransactionEntryAction.selectCategoryOrTransferAccount.value),
      ),
    );

    // The page saves when it's closed
    await tester.pumpWidget(const SizedBox());
    expect(UserPreferencesService().transactionEntryFlow.actions, const [
      TransactionEntryAction.selectCategoryOrTransferAccount,
      TransactionEntryAction.selectAccount,
      TransactionEntryAction.inputAmount,
      TransactionEntryAction.inputTitle,
    ]);
  });

  testWidgets("an account moves one place down", (tester) async {
    for (final String name in const ["Cash", "Bank", "Savings"]) {
      ObjectBox().box<Account>().put(
        Account(
          name: name,
          currency: "USD",
          iconCode: const IconFlowIcon(Symbols.circle_rounded).toString(),
          sortOrder: ObjectBox().box<Account>().count(),
        ),
      );
    }

    await open(
      tester,
      const Scaffold(body: AccountsTab()),
      accounts: ObjectBox().box<Account>().getAll(),
    );
    await tester.tap(find.byIcon(Symbols.reorder_rounded));
    await tester.pumpAndSettle();

    Finder card(String name) => find.byWidgetPredicate(
      (widget) => widget is AccountCard && widget.account.name == name,
    );
    await dragOnePlaceDown(tester, card("Cash"), card("Bank"));

    List<String> savedOrder() =>
        (ObjectBox().box<Account>().getAll()
              ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)))
            .map((account) => account.name)
            .toList();

    // Saved in another isolate, which can take a while on a busy machine
    for (int i = 0; i < 100 && savedOrder().first != "Bank"; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
    }

    expect(savedOrder(), ["Bank", "Cash", "Savings"]);
  });
}
