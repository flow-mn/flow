import "dart:io";

import "package:file_picker/file_picker.dart";
import "package:flow/sync/import.dart";
import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  final TestWidgetsFlutterBinding binding =
      TestWidgetsFlutterBinding.ensureInitialized();

  test("importing on desktop keeps a file from the temp folder", () async {
    final Directory temp = await Directory.systemTemp.createTemp("flow_import");
    addTearDown(() => temp.delete(recursive: true));

    final File backup = await File(
      "test/import/valid-1.csv",
    ).copy("${temp.path}/backup.csv");

    FilePickerPlatform.instance = _FakeFilePicker(_PickedFile(backup.uri));
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel("plugins.flutter.io/path_provider"),
      (_) async => temp.path,
    );

    await importBackup();

    expect(await backup.exists(), isTrue);
  });
}

final class _PickedFile extends PlatformFile {
  @override
  final Uri uri;

  _PickedFile(this.uri);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFilePicker extends FilePickerPlatform {
  final PlatformFile file;

  _FakeFilePicker(this.file);

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => file;
}
