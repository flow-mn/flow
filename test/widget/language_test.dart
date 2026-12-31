import "package:flow/l10n/flow_localizations.dart";
import "package:flow/main.dart";
import "package:flow/objectbox.dart";
import "package:flow/prefs/local_preferences.dart";
import "package:flow/routes/preferences_page.dart";
import "package:flow/services/user_preferences.dart";
import "package:flutter/material.dart" hide Flow;
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_symbols_icons_flow/symbols.dart";

import "../database_test.dart" show objectboxTestRootDir;
import "../objectbox_erase.dart";
import "flow_test_app.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await FlowLocalizations(const Locale("en")).load();
    await ObjectBox.initialize(
      customDirectory: objectboxTestRootDir().path,
      subdirectory: "language",
    );
    await initializeTestPreferences();
    await UserPreferencesService().initialize();
  });

  tearDown(() => LocalPreferences().localeOverride.remove());

  tearDownAll(() async {
    await testCleanupObject(
      instance: ObjectBox(),
      directory: ObjectBox.appDataDirectory,
    );
  });

  for (final (List<Locale> device, Locale expected) in const [
    ([Locale("pt", "BR")], Locale("en")),
    (<Locale>[], Locale("en")),
    ([Locale("mn", "MN")], Locale("mn", "MN")),
    ([Locale("de", "AT")], Locale("de", "DE")),
    ([Locale("pt", "BR"), Locale("pl", "PL")], Locale("pl", "PL")),
    (
      [
        Locale.fromSubtags(
          languageCode: "zh",
          scriptCode: "Hant",
          countryCode: "US",
        ),
      ],
      Locale("zh", "TW"),
    ),
    (
      [
        Locale.fromSubtags(
          languageCode: "zh",
          scriptCode: "Hans",
          countryCode: "TW",
        ),
      ],
      Locale("zh", "CN"),
    ),
  ]) {
    testWidgets("a device set to $device gets $expected", (tester) async {
      tester.platformDispatcher.localesTestValue = device;
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);

      await tester.pumpWidget(const Flow());

      final MaterialApp app = tester.widget(find.byType(MaterialApp));

      expect(
        basicLocaleListResolution([app.locale!], app.supportedLocales),
        expected,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
    });
  }

  testWidgets("the language picker marks the language in use", (tester) async {
    await tester.pumpWidget(
      flowTestApp(
        locale: const Locale("de", "DE"),
        accounts: const [],
        categories: const [],
        routes: [
          GoRoute(
            path: "/",
            builder: (context, state) => const PreferencesPage(),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Symbols.language_rounded));
    await tester.pumpAndSettle();

    Finder option(Locale locale) => find.byWidgetPredicate(
      (widget) => widget is RadioListTile<Locale> && widget.value == locale,
    );
    bool isMarked(Locale locale) =>
        tester.widget<RadioListTile<Locale>>(option(locale)).selected;

    expect(isMarked(const Locale("de", "DE")), isTrue);
    expect(isMarked(const Locale("en")), isFalse);

    await tester.tap(option(const Locale("en")));
    await tester.pumpAndSettle();

    expect(LocalPreferences().localeOverride.get(), const Locale("en"));
  });
}
