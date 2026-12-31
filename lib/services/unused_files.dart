import "dart:io";

import "package:flow/entity/account.dart";
import "package:flow/entity/category.dart";
import "package:flow/entity/goal.dart";
import "package:flow/entity/profile.dart";
import "package:flow/entity/transaction_tag.dart";
import "package:flow/objectbox.dart";
import "package:flow/prefs/transitive.dart";
import "package:flow/services/file_attachment.dart";
import "package:flow/utils/should_execute_scheduled_task.dart";
import "package:flow/utils/was_changed_within.dart";
import "package:logging/logging.dart";
import "package:path/path.dart" as path;

final Logger _log = Logger("UnusedFilesService");

class UnusedFilesService {
  static UnusedFilesService? _instance;

  static const Duration cleanupInterval = Duration(days: 7);

  factory UnusedFilesService() => _instance ??= UnusedFilesService._internal();

  UnusedFilesService._internal() {
    // Constructor
  }

  Set<String> _getUsedImageNames() {
    final List<String?> iconCodes = [
      ...ObjectBox().box<Account>().getAll().map((x) => x.iconCode),
      ...ObjectBox().box<Category>().getAll().map((x) => x.iconCode),
      ...ObjectBox().box<TransactionTag>().getAll().map((x) => x.iconCode),
      ...ObjectBox().box<Goal>().getAll().map((x) => x.iconCode),
    ];

    return {
      ...iconCodes.nonNulls.map(path.basename),
      ...ObjectBox().box<Profile>().getAll().map((x) => x.imagePath),
    };
  }

  Future<int> deleteAll({Duration minAge = Duration.zero}) async {
    final int images = await _deleteImages(minAge: minAge);
    final int attachments = await FileAttachmentService().deleteAllOrphans(
      minAge: minAge,
    );

    return images + attachments;
  }

  Future<void> cleanUpIfDue({Duration minAge = const Duration(days: 1)}) async {
    final lastRanAt = TransitiveLocalPreferences().lastUnusedFilesCleanupRanAt;

    if (!shouldExecuteScheduledTask(cleanupInterval, lastRanAt.get())) return;

    // Erased data makes every file look unused
    if (ObjectBox().box<Account>().isEmpty()) return;

    final int deleted = await deleteAll(minAge: minAge);
    await lastRanAt.set(DateTime.now());

    _log.info("Deleted $deleted unused files");
  }

  /// Must be called before erasing data. If the import that follows doesn't
  /// finish, files that were in use look unused, and the user may still need
  /// them.
  Future<void> postponeCleanup() => TransitiveLocalPreferences()
      .lastUnusedFilesCleanupRanAt
      .set(DateTime.now());

  Future<int> _deleteImages({required Duration minAge}) async {
    final List<File> unused;

    try {
      final Directory directory = Directory(ObjectBox.imagesDirectory);

      if (!directory.existsSync()) return 0;

      final Set<String> usedNames = _getUsedImageNames();

      unused = directory
          .listSync(followLinks: false)
          .whereType<File>()
          .where((file) => path.extension(file.path).toLowerCase() == ".png")
          .where((file) => !usedNames.contains(path.basename(file.path)))
          .where((file) => !wasChangedWithin(minAge, file))
          .toList();
    } catch (e, stackTrace) {
      _log.severe("Failed to look for unused images", e, stackTrace);
      return 0;
    }

    int deleted = 0;

    for (final File file in unused) {
      try {
        await file.delete();
        deleted++;
      } catch (e, stackTrace) {
        _log.warning("Failed to delete image ${file.path}", e, stackTrace);
      }
    }

    return deleted;
  }
}
