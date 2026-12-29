import "dart:io";

import "package:flow/entity/profile.dart";
import "package:flow/graceful_migrations.dart";
import "package:flow/objectbox.dart";
import "package:flutter_test/flutter_test.dart";
import "package:path/path.dart" as path;

import "../database_test.dart" show objectboxTestRootDir;
import "../objectbox_erase.dart";
import "../widget/flow_test_app.dart";

void main() {
  late Profile profile;

  File old() => File(path.join(ObjectBox.appDataDirectory, profile.imagePath));
  File current() =>
      File(path.join(ObjectBox.imagesDirectory, profile.imagePath));

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();

    await ObjectBox.initialize(
      customDirectory: objectboxTestRootDir().path,
      subdirectory: "setup_profile_photo",
    );
  });

  setUp(() async {
    await initializeTestPreferences();

    ObjectBox().box<Profile>().removeAll();
    profile = Profile(name: "Me");
    ObjectBox().box<Profile>().put(profile);
  });

  tearDownAll(() async {
    await testCleanupObject(
      instance: ObjectBox(),
      directory: ObjectBox.appDataDirectory,
    );
  });

  test("the photo picked during setup is moved to where it's read", () async {
    old().writeAsStringSync("setup");

    await migrateSetupProfilePhoto();

    expect(current().readAsStringSync(), "setup");
    expect(old().existsSync(), isFalse);
  });

  test("a photo set later is kept", () async {
    old().writeAsStringSync("setup");
    current()
      ..createSync(recursive: true)
      ..writeAsStringSync("later");

    await migrateSetupProfilePhoto();

    expect(current().readAsStringSync(), "later");
  });

  test("a UUID made up to point at another file moves nothing", () async {
    final File other = File(path.join(ObjectBox.appDataDirectory, "other.db"))
      ..writeAsStringSync("content");

    // Paths end at the null character, which would drop the ".png"
    ObjectBox().box<Profile>().put(profile..uuid = "other.db\u0000");

    await migrateSetupProfilePhoto();

    expect(other.existsSync(), isTrue);
  });
}
