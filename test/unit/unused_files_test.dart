import "dart:io";

import "package:archive/archive_io.dart";
import "package:flow/data/flow_icon.dart";
import "package:flow/entity/account.dart";
import "package:flow/entity/category.dart";
import "package:flow/entity/file_attachment.dart";
import "package:flow/entity/goal.dart";
import "package:flow/entity/profile.dart";
import "package:flow/entity/transaction.dart";
import "package:flow/entity/transaction_tag.dart";
import "package:flow/objectbox.dart";
import "package:flow/prefs/transitive.dart";
import "package:flow/services/unused_files.dart";
import "package:flow/sync/export/export_v2.dart";
import "package:flutter_test/flutter_test.dart";
import "package:path/path.dart" as path;
import "package:uuid/uuid.dart";

import "../database_test.dart" show objectboxTestRootDir;
import "../objectbox_erase.dart";
import "../widget/flow_test_app.dart";

void main() {
  File image(String name) => File(path.join(ObjectBox.imagesDirectory, name));

  File attached(String relativePath) =>
      File(path.join(ObjectBox.filesDirectory, relativePath));

  void write(File file) => file
    ..createSync(recursive: true)
    ..writeAsStringSync("content");

  String icon(String name) =>
      ImageFlowIcon("${ObjectBox.imagesDirectoryName}/$name").toString();

  Account account({String? iconCode}) => Account(
    name: "Cash",
    currency: "USD",
    iconCode: iconCode ?? FlowIconData.emoji("C").toString(),
  );

  Transaction transactionWith(FileAttachment attachment) => Transaction(
    uuid: const Uuid().v4(),
    amount: -1.0,
    currency: "USD",
    transactionDate: DateTime.now(),
  )..setAttachments([attachment]);

  Set<String> remainingImages() => Directory(
    ObjectBox.imagesDirectory,
  ).listSync().map((file) => path.basename(file.path)).toSet();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();

    await ObjectBox.initialize(
      customDirectory: objectboxTestRootDir().path,
      subdirectory: "unused_files",
    );
    await initializeTestPreferences();
  });

  setUp(() async {
    ObjectBox().box<Account>().removeAll();
    ObjectBox().box<Category>().removeAll();
    ObjectBox().box<TransactionTag>().removeAll();
    ObjectBox().box<Goal>().removeAll();
    ObjectBox().box<Profile>().removeAll();
    ObjectBox().box<Transaction>().removeAll();
    ObjectBox().box<FileAttachment>().removeAll();
    await TransitiveLocalPreferences().lastUnusedFilesCleanupRanAt.remove();

    for (final String directory in [
      ObjectBox.imagesDirectory,
      ObjectBox.filesDirectory,
    ]) {
      if (Directory(directory).existsSync()) {
        Directory(directory).deleteSync(recursive: true);
      }
    }
  });

  tearDownAll(() async {
    await testCleanupObject(
      instance: ObjectBox(),
      directory: ObjectBox.appDataDirectory,
    );
  });

  Set<String> putEntitiesWithImages() {
    final Profile profile = Profile(name: "Me");

    ObjectBox().box<Account>().put(account(iconCode: icon("account.png")));
    ObjectBox().box<Category>().put(
      Category(name: "Food", iconCode: icon("category.png")),
    );
    ObjectBox().box<TransactionTag>().put(
      TransactionTag(title: "Trip", iconCode: icon("tag.png")),
    );
    ObjectBox().box<Goal>().put(
      Goal(
        name: "House",
        targetBalance: 1.0,
        currency: "USD",
        range: null,
        iconCode: icon("goal.png"),
      ),
    );
    ObjectBox().box<Profile>().put(profile);

    final Set<String> names = {
      "account.png",
      "category.png",
      "tag.png",
      "goal.png",
      profile.imagePath,
    };

    for (final String name in names) {
      write(image(name));
    }

    return names;
  }

  test("only images that nothing uses are deleted", () async {
    final Set<String> used = putEntitiesWithImages();
    write(image("unused.png"));

    expect(await UnusedFilesService().deleteAll(), 1);
    expect(remainingImages(), used);
  });

  test("a backup has only the images it refers to", () async {
    final Set<String> used = putEntitiesWithImages();
    write(image("unused.png"));

    final File zip = await generateBackupZipV2();
    addTearDown(zip.delete);

    final Set<String> exported = ZipDecoder()
        .decodeBytes(zip.readAsBytesSync())
        .files
        .where((file) => file.isFile && file.name.endsWith(".png"))
        .map((file) => path.basename(file.name))
        .toSet();

    expect(exported, used.difference({"goal.png"}));
  });

  test("attachments of transactions are kept, even in the trash", () async {
    for (final bool isDeleted in [false, true]) {
      final FileAttachment attachment = FileAttachment(
        filePath: "files/linked-$isDeleted/receipt.pdf",
      );
      write(attachment.file);
      ObjectBox().box<Transaction>().put(
        transactionWith(attachment)..isDeleted = isDeleted,
      );
    }

    final FileAttachment unlinked = FileAttachment(
      filePath: "files/unlinked/receipt.pdf",
    );
    write(unlinked.file);
    ObjectBox().box<FileAttachment>().put(unlinked);

    write(attached("unregistered/receipt.pdf"));

    expect(await UnusedFilesService().deleteAll(), 2);
    expect(attached("linked-false/receipt.pdf").existsSync(), isTrue);
    expect(attached("linked-true/receipt.pdf").existsSync(), isTrue);
    expect(unlinked.file.existsSync(), isFalse);
    expect(attached("unregistered/receipt.pdf").existsSync(), isFalse);
    expect(ObjectBox().box<FileAttachment>().count(), 2);
  });

  test(
    "an attachment is kept if its name is in another Unicode form",
    () async {
      ObjectBox().box<Transaction>().put(
        transactionWith(FileAttachment(filePath: "files/a/caf\u00e9.pdf")),
      );

      final File onDisk = attached("a/cafe\u0301.pdf");
      write(onDisk);

      expect(await UnusedFilesService().deleteAll(), 0);
      expect(onDisk.existsSync(), isTrue);
    },
  );

  group("weekly cleanup", () {
    test("runs once a week", () async {
      ObjectBox().box<Account>().put(account());

      write(image("first.png"));
      await UnusedFilesService().cleanUpIfDue(minAge: Duration.zero);
      expect(remainingImages(), isEmpty);

      write(image("second.png"));
      await UnusedFilesService().cleanUpIfDue(minAge: Duration.zero);
      expect(remainingImages(), {"second.png"});

      await TransitiveLocalPreferences().lastUnusedFilesCleanupRanAt.set(
        DateTime.now().subtract(const Duration(days: 7)),
      );
      await UnusedFilesService().cleanUpIfDue(minAge: Duration.zero);
      expect(remainingImages(), isEmpty);
    });

    test("leaves files from the last day, even with an old date", () async {
      ObjectBox().box<Account>().put(account());

      final DateTime lastYear = DateTime.now().subtract(
        const Duration(days: 365),
      );

      final FileAttachment unlinked = FileAttachment(
        filePath: "files/unlinked/receipt.pdf",
      );
      final List<File> files = [
        image("new.png"),
        attached("unregistered/receipt.pdf"),
        unlinked.file,
      ];
      for (final File file in files) {
        write(file);
        file.setLastModifiedSync(lastYear);
      }
      ObjectBox().box<FileAttachment>().put(unlinked);

      await UnusedFilesService().cleanUpIfDue();

      expect(files.every((file) => file.existsSync()), isTrue);
      expect(ObjectBox().box<FileAttachment>().count(), 1);
    });

    test("waits for a week after the data is erased", () async {
      ObjectBox().box<Account>().put(account());
      write(image("unused.png"));

      await UnusedFilesService().postponeCleanup();
      await UnusedFilesService().cleanUpIfDue(minAge: Duration.zero);

      expect(remainingImages(), {"unused.png"});
    });

    test("does nothing while there are no accounts", () async {
      write(image("unused.png"));

      await UnusedFilesService().cleanUpIfDue(minAge: Duration.zero);

      expect(remainingImages(), {"unused.png"});
      expect(
        TransitiveLocalPreferences().lastUnusedFilesCleanupRanAt.get(),
        isNull,
      );
    });
  });
}
