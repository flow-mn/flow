import "package:flow/data/flow_icon.dart";
import "package:flow/entity/account.dart";
import "package:flow/entity/transaction.dart";
import "package:flow/l10n/flow_localizations.dart";
import "package:flow/objectbox.dart";
import "package:flow/widgets/grouped_transactions_list_view.dart";
import "package:flow/widgets/transaction_list_tile.dart";
import "package:flow/widgets/transactions_selection_controller.dart";
import "package:flutter/gestures.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_symbols_icons_flow/symbols.dart";
import "package:moment_dart/moment_dart.dart";
import "package:uuid/uuid.dart";

import "../database_test.dart" show objectboxTestRootDir;
import "../objectbox_erase.dart";
import "flow_test_app.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late final Account account;

  late Transaction lunch;
  late Transaction coffee;
  late Transaction rent;
  late TransactionsSelectionController selection;

  setUpAll(() async {
    await FlowLocalizations(const Locale("en")).load();
    await ObjectBox.initialize(
      customDirectory: objectboxTestRootDir().path,
      subdirectory: "long_press_select",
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
  });

  setUp(() {
    ObjectBox().box<Transaction>().removeAll();

    Transaction add(String title, DateTime transactionDate) {
      final Transaction transaction = Transaction(
        uuid: const Uuid().v4(),
        title: title,
        amount: -5.0,
        currency: "USD",
        transactionDate: transactionDate,
      )..setAccount(account);

      ObjectBox().box<Transaction>().put(transaction);

      return transaction;
    }

    lunch = add("Lunch", DateTime(2026, 12, 20, 12));
    coffee = add("Coffee", DateTime(2026, 12, 20, 8));
    rent = add("Rent", DateTime(2026, 12, 19, 10));

    selection = TransactionsSelectionController();
  });

  tearDownAll(() async {
    await testCleanupObject(
      instance: ObjectBox(),
      directory: ObjectBox.appDataDirectory,
    );
  });

  Finder row(Transaction transaction) => find.byWidgetPredicate(
    (widget) =>
        widget is TransactionListTile &&
        widget.transaction.uuid == transaction.uuid,
  );

  DateTime savedDate(Transaction transaction) =>
      ObjectBox().box<Transaction>().get(transaction.id)!.transactionDate;

  Future<void> openList(
    WidgetTester tester,
    GroupedTransactionsListViewType listType,
  ) async {
    final Widget list = GroupedTransactionsListView(
      listType: listType,
      selectionController: selection,
      transactions: {
        DayTimeRange.fromDateTime(lunch.transactionDate): [lunch, coffee],
        DayTimeRange.fromDateTime(rent.transactionDate): [rent],
      },
      headerBuilder: (_, range, _) => Text(range.from.toString()),
    );

    await tester.pumpWidget(
      flowTestApp(
        accounts: [account],
        categories: const [],
        routes: [
          GoRoute(
            path: "/",
            builder: (context, state) => Scaffold(
              body: listType.isSliver
                  ? CustomScrollView(slivers: [list])
                  : list,
            ),
          ),
          GoRoute(
            path: "/transaction/:id",
            builder: (context, state) =>
                Text("opened ${state.pathParameters["id"]}"),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> hold(
    WidgetTester tester,
    Transaction transaction, {
    List<double> thenDragBy = const [],
  }) async {
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(row(transaction)),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));

    for (final double dy in thenDragBy) {
      await gesture.moveBy(Offset(0.0, dy));
      await tester.pump(const Duration(milliseconds: 300));
    }

    await gesture.up();
    await tester.pumpAndSettle();
  }

  for (final GroupedTransactionsListViewType listType in const [
    GroupedTransactionsListViewType.reorderable,
    GroupedTransactionsListViewType.sliverReorderable,
  ]) {
    group("${listType.name} list", () {
      testWidgets("holding a row and letting go selects it", (tester) async {
        await openList(tester, listType);
        await hold(tester, coffee);

        expect(selection.selectedUuids, {coffee.uuid});
        expect(savedDate(coffee), coffee.transactionDate);

        await tester.tap(row(rent));
        await tester.pumpAndSettle();
        expect(selection.selectedUuids, {coffee.uuid, rent.uuid});
      });

      testWidgets("a shaky finger still selects", (tester) async {
        await openList(tester, listType);
        await hold(tester, coffee, thenDragBy: [4.0, -6.0, 5.0]);

        expect(selection.selectedUuids, {coffee.uuid});
        expect(savedDate(coffee), coffee.transactionDate);
      });

      testWidgets("dragging a held row moves it to another date", (
        tester,
      ) async {
        await openList(tester, listType);

        final double distance =
            tester.getCenter(row(rent)).dy - tester.getCenter(row(coffee)).dy;
        await hold(
          tester,
          coffee,
          thenDragBy: [distance / 2, distance / 2 + 8],
        );

        expect(savedDate(coffee), rent.transactionDate);
        expect(selection.active, isFalse);

        // Lets the undo toast run out
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();
      });

      testWidgets("dragging a row away and back does nothing", (tester) async {
        await openList(tester, listType);
        await hold(tester, coffee, thenDragBy: [70.0, -70.0]);

        expect(savedDate(coffee), coffee.transactionDate);
        expect(selection.active, isFalse);
      });
    });
  }

  testWidgets("long press toggles in a list without dragging", (tester) async {
    await openList(tester, GroupedTransactionsListViewType.list);

    await tester.longPress(row(coffee));
    await tester.pumpAndSettle();
    expect(selection.selectedUuids, {coffee.uuid});

    await tester.longPress(row(coffee));
    await tester.pumpAndSettle();
    expect(selection.active, isFalse);
  });

  for (final GroupedTransactionsListViewType listType
      in GroupedTransactionsListViewType.values) {
    testWidgets("tapping still opens in a ${listType.name} list", (
      tester,
    ) async {
      await openList(tester, listType);

      await tester.tap(row(lunch));
      await tester.pumpAndSettle();
      expect(find.text("opened ${lunch.id}"), findsOneWidget);
    });

    testWidgets("swiping still shows actions in a ${listType.name} list", (
      tester,
    ) async {
      await openList(tester, listType);

      await tester.drag(row(coffee), const Offset(-300.0, 0.0));
      await tester.pumpAndSettle();
      expect(find.byIcon(Symbols.delete_rounded), findsOneWidget);
      expect(selection.active, isFalse);
    });
  }
}
