import "package:flow/data/flow_icon.dart";
import "package:flow/entity/account.dart";
import "package:flow/entity/category.dart";
import "package:flow/entity/transaction.dart";
import "package:flow/entity/user_preferences/transaction_entry_flow.dart";
import "package:flow/l10n/extensions.dart";
import "package:flow/l10n/flow_localizations.dart";
import "package:flow/objectbox.dart";
import "package:flow/routes/transaction_page.dart";
import "package:flow/routes/transaction_page/title_input.dart";
import "package:flow/services/user_preferences.dart";
import "package:flow/widgets/general/flow_icon.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_symbols_icons_flow/symbols.dart";
import "package:uuid/uuid.dart";

import "../database_test.dart" show objectboxTestRootDir;
import "../objectbox_erase.dart";
import "flow_test_app.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late final Account account;
  late final List<Category> categories;

  setUpAll(() async {
    await FlowLocalizations(const Locale("en")).load();
    await ObjectBox.initialize(
      customDirectory: objectboxTestRootDir().path,
      subdirectory: "title_suggestions",
    );
    await initializeTestPreferences();

    final String iconCode = const IconFlowIcon(
      Symbols.circle_rounded,
    ).toString();

    ObjectBox().box<Account>().put(
      Account(name: "Cash", currency: "USD", iconCode: iconCode),
    );
    ObjectBox().box<Category>().putMany([
      Category(name: "Food", iconCode: iconCode),
      Category(name: "Transport", iconCode: iconCode),
      Category(name: "Refunds", iconCode: iconCode),
    ]);

    account = ObjectBox().box<Account>().getAll().single;
    categories = ObjectBox().box<Category>().getAll();

    void add(String title, double amount, int daysAgo, [String? category]) {
      ObjectBox().box<Transaction>().put(
        Transaction(
            uuid: const Uuid().v4(),
            title: title,
            amount: amount,
            currency: "USD",
            transactionDate: DateTime.now().subtract(Duration(days: daysAgo)),
          )
          ..setAccount(account)
          ..setCategory(
            categories.where((item) => item.name == category).firstOrNull,
          ),
      );
    }

    add("Coffee", -4.0, 30, "Transport");
    add("Coffee", -4.0, 3, "Food");
    add("Coffee", -4.0, 2);
    add("Coffee", 4.0, 1, "Refunds");
    add("Bus", -1.0, 5, "Transport");
    add("Mystery", -9.0, 4);
  });

  tearDownAll(() async {
    await testCleanupObject(
      instance: ObjectBox(),
      directory: ObjectBox.appDataDirectory,
    );
  });

  Finder suggestion(String title) => find.widgetWithText(ListTile, title);

  Finder category(String? name) => find.widgetWithText(
    ListTile,
    name ?? "transaction.edit.selectCategory".tr(),
  );

  Future<void> openPage(
    WidgetTester tester, {
    bool suggestTitles = true,
    bool fillCategoryFromTitle = true,
  }) async {
    UserPreferencesService().transactionEntryFlow = TransactionEntryFlow(
      actions: const [],
      suggestTitles: suggestTitles,
      fillCategoryFromTitle: fillCategoryFromTitle,
    );

    await tester.pumpWidget(
      flowTestApp(
        accounts: [account],
        categories: categories,
        routes: [
          GoRoute(
            path: "/",
            builder: (context, state) => const TransactionPage.create(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> typeTitle(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.byType(TitleInput));
    await tester.enterText(
      find.descendant(
        of: find.byType(TitleInput),
        matching: find.byType(TextField),
      ),
      text,
    );

    // The query runs in another isolate, so it needs real time to finish
    for (int i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  Future<void> pickTitle(WidgetTester tester, String title) async {
    await typeTitle(tester, title.substring(0, 3));
    await tester.tap(suggestion(title));
    await tester.pumpAndSettle();
  }

  testWidgets("fills the category last used with the picked title", (
    tester,
  ) async {
    await openPage(tester);
    expect(category(null), findsOneWidget);

    await typeTitle(tester, "cof");
    expect(
      find.descendant(
        of: suggestion("Coffee"),
        matching: find.byType(FlowIcon),
      ),
      findsOneWidget,
    );

    await pickTitle(tester, "Coffee");
    expect(category("Food"), findsOneWidget);
  });

  testWidgets("a filled category follows the next picked title", (
    tester,
  ) async {
    await openPage(tester);

    await pickTitle(tester, "Coffee");
    await pickTitle(tester, "Bus");
    expect(category("Transport"), findsOneWidget);

    await pickTitle(tester, "Mystery");
    expect(category(null), findsOneWidget);
  });

  testWidgets("keeps the category picked by the user", (tester) async {
    await openPage(tester);

    await tester.ensureVisible(category(null));
    await tester.tap(category(null));
    await tester.pumpAndSettle();
    await tester.tap(category("Transport"));
    await tester.pumpAndSettle();

    await pickTitle(tester, "Coffee");
    expect(category("Transport"), findsOneWidget);
    expect(category("Food"), findsNothing);
  });

  testWidgets("keeps having no category when the user picked that", (
    tester,
  ) async {
    await openPage(tester);

    await tester.ensureVisible(category(null));
    await tester.tap(category(null));
    await tester.pumpAndSettle();
    await tester.tap(find.text("category.skip".tr()));
    await tester.pumpAndSettle();

    await pickTitle(tester, "Coffee");
    expect(category(null), findsOneWidget);
  });

  testWidgets("only fills the title when filling categories is off", (
    tester,
  ) async {
    await openPage(tester, fillCategoryFromTitle: false);

    await typeTitle(tester, "cof");
    expect(
      find.descendant(
        of: suggestion("Coffee"),
        matching: find.byType(FlowIcon),
      ),
      findsNothing,
    );

    await pickTitle(tester, "Coffee");
    expect(find.text("Coffee"), findsOneWidget);
    expect(category(null), findsOneWidget);
  });

  testWidgets("shows no titles when suggestions are off", (tester) async {
    await openPage(tester, suggestTitles: false);

    await typeTitle(tester, "cof");
    expect(suggestion("Coffee"), findsNothing);
  });
}
