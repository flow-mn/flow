import "package:flow/data/flow_icon.dart";
import "package:flow/entity/account.dart";
import "package:flow/entity/file_attachment.dart";
import "package:flow/entity/transaction.dart";
import "package:flow/l10n/flow_localizations.dart";
import "package:flow/objectbox.dart";
import "package:flow/objectbox/objectbox.g.dart" show Box;
import "package:flow/widgets/transaction_list_tile.dart";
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

  setUpAll(() async {
    await FlowLocalizations(const Locale("en")).load();
    await ObjectBox.initialize(
      customDirectory: objectboxTestRootDir().path,
      subdirectory: "attachment_icon",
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

  tearDownAll(() async {
    await testCleanupObject(
      instance: ObjectBox(),
      directory: ObjectBox.appDataDirectory,
    );
  });

  Transaction build({List<FileAttachment> attachments = const []}) =>
      Transaction(
          uuid: const Uuid().v4(),
          title: "Lunch",
          amount: -5.0,
          currency: "USD",
          transactionDate: DateTime(2026, 12, 20, 12),
        )
        ..setAccount(account)
        ..setAttachments(attachments);

  Transaction saved(Transaction transaction) {
    final Box<Transaction> box = ObjectBox().box<Transaction>();

    return box.get(box.put(transaction))!;
  }

  Future<void> pump(WidgetTester tester, Transaction transaction) =>
      tester.pumpWidget(
        flowTestApp(
          accounts: [account],
          categories: const [],
          routes: [
            GoRoute(
              path: "/",
              builder: (context, state) => Scaffold(
                body: TransactionListTile(
                  key: ValueKey(transaction.uuid),
                  transaction: transaction,
                  recoverFromTrashFn: null,
                  moveToTrashFn: null,
                  combineTransfers: false,
                ),
              ),
            ),
          ],
        ),
      );

  testWidgets("marks transactions with an attachment", (tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();

    await pump(
      tester,
      saved(
        build(
          attachments: [FileAttachment(filePath: "files/receipt/receipt.jpg")],
        ),
      ),
    );

    expect(find.byIcon(Symbols.attach_file_rounded), findsOne);
    expect(find.bySemanticsLabel(RegExp("File attachments")), findsOne);

    semantics.dispose();
  });

  testWidgets("leaves others alone", (tester) async {
    await pump(tester, saved(build()));

    expect(find.text("Lunch", findRichText: true), findsOne);
    expect(find.byIcon(Symbols.attach_file_rounded), findsNothing);
  });

  testWidgets("works for transactions that aren't saved", (tester) async {
    await pump(tester, build());

    expect(find.text("Lunch", findRichText: true), findsOne);
    expect(find.byIcon(Symbols.attach_file_rounded), findsNothing);
  });
}
