import "dart:io";

import "package:flow/sync/model/csv/csv_parsed_transaction.dart";
import "package:flow/sync/model/csv/parsed_data.dart";
import "package:flow/sync/model/csv/parsers.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  test("A valid csv", () async {
    final valid = await CSVParsedData.fromFile(
      File("test/import/valid-1.csv"),
    ).then((v) => v as CSVParsedData?).catchError((e) => null);

    expect(valid, isNotNull);
    expect(valid?.accountNames.length, 3);
    expect(valid?.categoryNames.nonNulls.length, 24);
    expect(valid?.transactions.length, 81);
  });
  test("Cells that look like numbers keep their text", () async {
    final Directory directory = await Directory.systemTemp.createTemp();
    final File file = File("${directory.path}/numbers.csv");

    await file.writeAsString(
      "flow_title,flow_notes,flow_account_name,flow_amount,"
      "flow_date_of_transaction,flow_time_of_transaction_optional\n"
      '007,1.10,2024,"-1500.50",2026-12-28,13.30\n'
      'Lunch,"Rice, ""large""",Cash,-4,2026-12-28,09:05\n',
    );

    final CSVParsedData data = await CSVParsedData.fromFile(file);
    await directory.delete(recursive: true);

    final CSVParsedTransaction first = data.transactions.first;

    expect(first.title, "007");
    expect(first.notes, "1.10");
    expect(first.account, "2024");
    expect(first.amount, -1500.5);
    expect(first.transactionDate, DateTime(2026, 12, 28, 13, 30));

    expect(data.transactions.last.notes, 'Rice, "large"');
    expect(data.transactions.last.amount, -4.0);
  });
  test("An invalid csv", () async {
    final invalid = await CSVParsedData.fromFile(
      File("test/import/invalid-1.csv"),
    ).then((e) => e as dynamic).catchError((e) => e);

    expect(invalid, CSVCellParserError.invalidDate);
  });
}
