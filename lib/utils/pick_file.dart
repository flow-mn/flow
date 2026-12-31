import "dart:io";
import "dart:ui" as ui;

import "package:file_picker/file_picker.dart";
import "package:flow/l10n/extensions.dart";
import "package:flow/routes/utils/crop_square_image_page.dart";
import "package:flow/utils/extensions/toast.dart";
import "package:flow/utils/is_desktop.dart";
import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:image_picker/image_picker.dart";
import "package:logging/logging.dart";
import "package:path_provider/path_provider.dart";

final Logger _log = Logger("PickFile");

Future<File?> pickImportFile({String? dialogTitle}) async {
  await clearPickerCache();

  final PlatformFile? file = await FilePicker.pickFile(
    dialogTitle: dialogTitle ?? "sync.import.pickFile".tr(),
    initialDirectory: await getApplicationDocumentsDirectory()
        .then<String?>((value) => value.path)
        .catchError((_) => null),
  );

  if (file == null) {
    return null;
  }

  return File(file.path!);
}

Future<List<XFile>?> pickFiles() async {
  await clearPickerCache();

  final List<PlatformFile> files = await FilePicker.pickFiles(
    dialogTitle: "fileAttachment.pick".tr(),
    initialDirectory: await getApplicationDocumentsDirectory()
        .then<String?>((value) => value.path)
        .catchError((_) => null),
  );

  if (files.isEmpty) {
    return null;
  }

  return files.map((platformFile) => platformFile.xFile).toList();
}

/// On mobile, picking hands over a copy, which for a backup is plaintext. On
/// desktop it's the user's own file.
Future<void> clearPickerCache() async {
  if (isDesktop()) return;

  try {
    await FilePicker.clearTemporaryFiles();
  } catch (e) {
    _log.warning("Failed to clear file picker cache", e);
  }
}

Future<XFile?> pickImage({
  ImageSource source = ImageSource.gallery,
  double? maxWidth,
  double? maxHeight,
}) async {
  final xfile = ImagePicker().pickImage(
    source: source,
    maxHeight: maxHeight,
    maxWidth: maxWidth,
    requestFullMetadata: false,
    imageQuality: 100,
  );

  return xfile;
}

Future<List<XFile>?> pickMultipleMediaFiles({
  double? maxWidth,
  double? maxHeight,
  int? limit,
}) async {
  final xFiles = await ImagePicker().pickMultipleMedia(
    maxHeight: maxHeight,
    maxWidth: maxWidth,
    requestFullMetadata: false,
    imageQuality: 99,
    limit: limit,
  );

  return xFiles;
}

Future<ui.Image?> pickAndCropSquareImage(
  BuildContext context, {
  double? maxDimension,
}) async {
  final xfile = await pickImage(maxWidth: 512, maxHeight: 512);

  if (xfile == null) {
    if (context.mounted) {
      context.showErrorToast(error: "error.input.noImagePicked".t(context));
    }
    return null;
  }
  if (!context.mounted) return null;

  final cropped = await context.push<ui.Image>(
    "/utils/cropsquare",
    extra: CropSquareImagePageProps(file: File(xfile.path)),
  );

  if (cropped == null) {
    if (context.mounted) {
      context.showErrorToast(error: "error.input.cropFailed".t(context));
    }
    return null;
  }

  return cropped;
}
