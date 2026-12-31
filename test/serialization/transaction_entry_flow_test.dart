import "package:flow/entity/user_preferences/transaction_entry_flow.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("Settings saved by an older version keep title suggestions on", () {
    final TransactionEntryFlow flow = TransactionEntryFlow.deserialize(
      '{"actions":["inputAmount"],"abandonUponActionCancelled":true,'
      '"skipSelectedFields":false}',
    );

    expect(flow.actions, const [TransactionEntryAction.inputAmount]);
    expect(flow.skipSelectedFields, isFalse);
    expect(flow.suggestTitles, isTrue);
    expect(flow.fillCategoryFromTitle, isTrue);
  });

  test("Turned off title suggestions stay off", () {
    final TransactionEntryFlow flow = TransactionEntryFlow.deserialize(
      const TransactionEntryFlow(
        actions: [],
        suggestTitles: false,
        fillCategoryFromTitle: false,
      ).serialize(),
    );

    expect(flow.suggestTitles, isFalse);
    expect(flow.fillCategoryFromTitle, isFalse);
  });
}
