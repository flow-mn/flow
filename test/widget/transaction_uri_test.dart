import "dart:async";
import "dart:convert";

import "package:flow/data/flow_icon.dart";
import "package:flow/data/transaction_multi_programmable_object.dart";
import "package:flow/data/transaction_programmable_object.dart";
import "package:flow/entity/account.dart";
import "package:flow/entity/transaction.dart";
import "package:flow/entity/user_preferences/transaction_entry_flow.dart";
import "package:flow/l10n/flow_localizations.dart";
import "package:flow/objectbox.dart";
import "package:flow/routes/transaction_page.dart";
import "package:flow/services/user_preferences.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_symbols_icons_flow/symbols.dart";

import "../database_test.dart" show objectboxTestRootDir;
import "../objectbox_erase.dart";
import "flow_test_app.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late final Account account;

  setUpAll(() async {
    await FlowLocalizations(const Locale("en")).load();
    await ObjectBox.initialize(
      customDirectory: objectboxTestRootDir().path,
      subdirectory: "transaction_uri",
    );
    await initializeTestPreferences();

    ObjectBox().box<Account>().put(
      Account(
        name: "Cash",
        currency: "USD",
        iconCode: const IconFlowIcon(Symbols.circle_rounded).toString(),
      ),
    );
    account = ObjectBox().box<Account>().getAll().single;

    UserPreferencesService().transactionEntryFlow = const TransactionEntryFlow(
      actions: [],
    );
  });

  tearDownAll(() async {
    await testCleanupObject(
      instance: ObjectBox(),
      directory: ObjectBox.appDataDirectory,
    );
  });

  Future<double> saveFromUri(WidgetTester tester, String query) async {
    ObjectBox().box<Transaction>().removeAll();

    await tester.pumpWidget(
      flowTestApp(
        accounts: [account],
        categories: const [],
        routes: [
          GoRoute(
            path: "/",
            builder: (context, state) => const Scaffold(body: Text("home")),
          ),
          GoRoute(
            path: "/transaction/new",
            builder: (context, state) => TransactionPage.create(
              params: TransactionProgrammableObject.fromUri(state.uri),
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    unawaited(
      GoRouter.of(
        tester.element(find.text("home")),
      ).push("/transaction/new?fromAccountUuid=${account.uuid}&$query"),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Symbols.check_rounded));
    await tester.pumpAndSettle();

    return ObjectBox().box<Transaction>().getAll().single.amount;
  }

  for (final (String query, double expected) in [
    ("type=expense&amount=42", -42.0),
    ("type=expense&amount=-42", -42.0),
    ("amount=42", -42.0),
    ("amount=-42", -42.0),
    ("type=income&amount=42", 42.0),
    ("type=income&amount=-42", 42.0),
  ]) {
    testWidgets("$query saves $expected", (tester) async {
      expect(await saveFromUri(tester, query), expected);
    });
  }

  for (final (String? type, double amount, double expected) in [
    (null, 42.0, -42.0),
    (null, -42.0, -42.0),
    ("expense", 42.0, -42.0),
    ("income", 42.0, 42.0),
    ("income", -42.0, 42.0),
  ]) {
    test("batch with type $type and amount $amount saves $expected", () {
      ObjectBox().box<Transaction>().removeAll();

      final String json = jsonEncode({
        "t": [
          {"type": ?type, "amount": amount, "fromAccountUuid": account.uuid},
        ],
      });

      TransactionMultiProgrammableObject.fromUri(
        Uri(path: "/transaction/batch-import", queryParameters: {"json": json}),
      )!.save();

      expect(ObjectBox().box<Transaction>().getAll().single.amount, expected);
    });
  }
}
