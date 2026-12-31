import "dart:convert";
import "dart:io";

import "package:flow/entity/account.dart";
import "package:flow/entity/backup_entry.dart";
import "package:flow/entity/category.dart";
import "package:flow/entity/file_attachment.dart";
import "package:flow/entity/profile.dart";
import "package:flow/entity/transaction.dart";
import "package:flow/entity/transaction_tag.dart";
import "package:flow/objectbox.dart";
import "package:flow/prefs/transitive.dart";
import "package:flow/sync/export/export_v2.dart";
import "package:flow/sync/import/import_v2.dart";
import "package:flow/sync/model/model_v2.dart";
import "package:flutter_test/flutter_test.dart";
import "package:path/path.dart" as path;

import "../database_test.dart" show objectboxTestRootDir;
import "../objectbox_erase.dart";
import "../widget/flow_test_app.dart";
import "v1_populate.dart";

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();

    // Left behind if a previous run was killed
    final Directory previous = Directory(
      path.join(objectboxTestRootDir().path, "sync/v2_import"),
    );
    if (previous.existsSync()) previous.deleteSync(recursive: true);

    await ObjectBox.initialize(
      customDirectory: objectboxTestRootDir().path,
      subdirectory: "sync/v2_import",
    );
    await initializeTestPreferences();
  });

  tearDownAll(() async {
    await testCleanupObject(
      instance: ObjectBox(),
      directory: ObjectBox.appDataDirectory,
    );
  });

  test("erasing leaves only the backup history, and never hangs", () async {
    ObjectBox().box<BackupEntry>().put(
      BackupEntry(
        filePath: "backup.zip",
        type: BackupEntryType.manual.value,
        fileExt: "zip",
      ),
    );

    for (int i = 0; i < 30; i++) {
      ObjectBox().box<Account>().put(
        Account(name: "Cash", currency: "USD", iconCode: ""),
      );
      ObjectBox().box<Category>().put(Category(name: "Food", iconCode: ""));
      ObjectBox().box<TransactionTag>().put(TransactionTag(title: "Trip"));
      ObjectBox().box<Profile>().put(Profile(name: "Me"));
      ObjectBox().box<FileAttachment>().put(
        FileAttachment(filePath: "files/a/receipt.pdf"),
      );

      await ObjectBox().eraseMainData();

      expect(ObjectBox().box<Account>().isEmpty(), isTrue);
      expect(ObjectBox().box<Category>().isEmpty(), isTrue);
      expect(ObjectBox().box<TransactionTag>().isEmpty(), isTrue);
      expect(ObjectBox().box<Profile>().isEmpty(), isTrue);
      expect(ObjectBox().box<FileAttachment>().isEmpty(), isTrue);
    }

    expect(ObjectBox().box<BackupEntry>().count(), 1);
  });

  test("restoring a backup replaces the data with it", () async {
    await populateDummyData(50);
    ObjectBox().box<Profile>().put(Profile(name: "Me"));

    final int accounts = ObjectBox().box<Account>().count();
    final int categories = ObjectBox().box<Category>().count();
    final int transactions = ObjectBox().box<Transaction>().count();
    final String backup = await generateBackupJSONContentV2();

    ObjectBox().box<Account>().put(
      Account(name: "Made after the backup", currency: "USD", iconCode: ""),
    );
    await TransitiveLocalPreferences().lastUnusedFilesCleanupRanAt.remove();

    // The safety backup needs plugins that aren't there in tests
    await ImportV2(
      SyncModelV2.fromJson(jsonDecode(backup) as Map<String, dynamic>),
    ).execute(ignoreSafetyBackupFail: true);

    expect(ObjectBox().box<Account>().count(), accounts);
    expect(ObjectBox().box<Category>().count(), categories);
    expect(ObjectBox().box<Transaction>().count(), transactions);
    expect(ObjectBox().box<Profile>().getAll().single.name, "Me");
    expect(
      TransitiveLocalPreferences().lastUnusedFilesCleanupRanAt.get(),
      isNotNull,
    );
  });
}
