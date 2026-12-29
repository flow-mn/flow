import "dart:io";

import "package:cross_file/cross_file.dart";
import "package:flow/entity/file_attachment.dart";
import "package:flow/entity/transaction.dart";
import "package:flow/objectbox.dart";
import "package:flow/objectbox/objectbox.g.dart";
import "package:flow/utils/was_changed_within.dart";
import "package:logging/logging.dart";
import "package:path/path.dart" as path;
import "package:uuid/uuid.dart";

final Logger _log = Logger("FileAttachmentService");

class FileAttachmentService {
  static FileAttachmentService? _instance;

  final List<FileAttachment> _markedForCleanupCheck = [];

  factory FileAttachmentService() =>
      _instance ??= FileAttachmentService._internal();

  FileAttachmentService._internal() {
    // Constructor
  }

  void upsertManySync(List<FileAttachment> fileAttachments) {
    try {
      final box = ObjectBox().box<FileAttachment>();
      box.putMany(fileAttachments);
    } catch (e, stackTrace) {
      _log.severe("Failed to upsert FileAttachments", e, stackTrace);
    }
  }

  void markForCleanupCheck(FileAttachment fileAttachment) {
    _markedForCleanupCheck.add(fileAttachment);
  }

  void performCleanupCheck() {
    for (final fileAttachment in _markedForCleanupCheck) {
      try {
        deleteIfOrphan(fileAttachment);
      } catch (e) {
        _log.warning(
          "Failed to perform cleanup check for FileAttachment ${fileAttachment.id}",
          e,
        );
      }
    }
    _markedForCleanupCheck.clear();
  }

  Future<int> deleteAllOrphans({Duration minAge = Duration.zero}) async {
    final List<File> unregistered;

    try {
      final Box<FileAttachment> box = ObjectBox().box<FileAttachment>();

      // Sync, since ObjectBox can deadlock when many async writes overlap, and
      // this also runs at launch
      box.removeMany(
        box
            .getAll()
            .where((attachment) => !wasChangedWithin(minAge, attachment.file))
            .where(_isOrphan)
            .map((attachment) => attachment.id)
            .toList(),
      );

      final Directory directory = Directory(ObjectBox.filesDirectory);

      if (!directory.existsSync()) return 0;

      // Every attachment has its own folder, so there's no need to rely on file
      // names, which can be equal but in different Unicode forms.
      final Set<String> registeredFolders = box
          .getAll()
          .map((attachment) => path.normalize(attachment.file.parent.path))
          .toSet();

      unregistered = directory
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()
          .where(
            (file) =>
                !registeredFolders.contains(path.normalize(file.parent.path)),
          )
          .where((file) => !wasChangedWithin(minAge, file))
          .toList();
    } catch (e, stackTrace) {
      _log.severe("Failed to look for orphaned files", e, stackTrace);
      return 0;
    }

    int deleted = 0;

    for (final File file in unregistered) {
      try {
        await file.delete();
        deleted++;
      } catch (e, stackTrace) {
        _log.warning("Failed to delete file at ${file.path}", e, stackTrace);
      }
    }

    return deleted;
  }

  Future<bool> delete(FileAttachment fileAttachment) async {
    try {
      await ObjectBox().box<FileAttachment>().removeAsync(fileAttachment.id);

      try {
        await fileAttachment.file.delete();
      } catch (e, stackTrace) {
        _log.warning(
          "Failed to delete file at ${fileAttachment.filePath}",
          e,
          stackTrace,
        );
      }

      return true;
    } catch (e, stackTrace) {
      _log.severe("Failed to delete FileAttachment", e, stackTrace);
      return false;
    }
  }

  bool _isOrphan(FileAttachment fileAttachment) {
    final QueryBuilder<Transaction> qb = ObjectBox().box<Transaction>().query();
    qb.linkMany(
      Transaction_.attachments,
      FileAttachment_.uuid.equals(fileAttachment.uuid),
    );
    final Query<Transaction> query = qb.build();

    try {
      return query.count() == 0;
    } finally {
      query.close();
    }
  }

  Future<bool> deleteIfOrphan(FileAttachment fileAttachment) async {
    try {
      if (!_isOrphan(fileAttachment)) return false;

      return await delete(fileAttachment);
    } catch (e, stackTrace) {
      _log.severe("Failed to delete FileAttachment", e, stackTrace);
      return false;
    }
  }

  /// Returns the path for [ImageFlowIcon]
  Future<FileAttachment?> createFromXFile(XFile xFile) async {
    try {
      final String fileName = "${const Uuid().v4()}/${xFile.name}";
      final File file = File(path.join(ObjectBox.filesDirectory, fileName));
      await file.create(recursive: true);
      await File(xFile.path).copy(file.path);

      final fileAttachment = FileAttachment(
        filePath: "${ObjectBox.filesDirectoryName}/$fileName",
      );
      markForCleanupCheck(fileAttachment);
      return fileAttachment;
    } catch (e, stackTrace) {
      _log.warning(
        "Couldn't create file attachment from $xFile",
        e,
        stackTrace,
      );
      return null;
    }
  }
}
