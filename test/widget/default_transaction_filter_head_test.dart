import "package:flow/data/flow_icon.dart";
import "package:flow/data/string_multi_filter.dart";
import "package:flow/data/transaction_filter.dart";
import "package:flow/entity/category.dart";
import "package:flow/entity/transaction_tag.dart";
import "package:flow/l10n/flow_localizations.dart";
import "package:flow/objectbox.dart";
import "package:flow/prefs/transitive.dart";
import "package:flow/providers/accounts_provider.dart";
import "package:flow/providers/categories_provider.dart";
import "package:flow/providers/transaction_tags_provider.dart";
import "package:flow/theme/color_themes/registry.dart";
import "package:flow/theme/theme.dart";
import "package:flow/widgets/default_transaction_filter_head.dart";
import "package:flutter/foundation.dart" hide Category;
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_symbols_icons_flow/symbols.dart";
import "package:shared_preferences/shared_preferences.dart";

import "../database_test.dart" show objectboxTestRootDir;
import "../objectbox_erase.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late final List<Category> categories;
  late final List<TransactionTag> tags;

  setUpAll(() async {
    await FlowLocalizations(const Locale("en")).load();
    await ObjectBox.initialize(
      customDirectory: objectboxTestRootDir().path,
      subdirectory: "filter_head",
    );
    TransitiveLocalPreferences.initialize(_MemoryPreferences());

    final String iconCode = const IconFlowIcon(
      Symbols.circle_rounded,
    ).toString();

    ObjectBox().box<Category>().putMany([
      Category(name: "Food", iconCode: iconCode),
      Category(name: "Rent", iconCode: iconCode),
    ]);
    ObjectBox().box<TransactionTag>().putMany([
      TransactionTag(title: "Trip"),
      TransactionTag(title: "Work"),
    ]);

    categories = ObjectBox().box<Category>().getAll();
    tags = ObjectBox().box<TransactionTag>().getAll();
  });

  tearDownAll(() async {
    await testCleanupObject(
      instance: ObjectBox(),
      directory: ObjectBox.appDataDirectory,
    );
  });

  Future<TransactionFilter?> toggle(
    WidgetTester tester, {
    required TransactionFilter current,
    required IconData chip,
    required String item,
  }) async {
    TransactionFilter? result;

    await tester.pumpWidget(
      _testApp(
        categories: categories,
        tags: tags,
        current: current,
        onChanged: (filter) => result = filter,
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byIcon(chip));
    await tester.tap(find.byIcon(chip));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(of: find.byType(BottomSheet), matching: find.text(item)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text("Done"));
    await tester.pumpAndSettle();

    return result;
  }

  testWidgets("deselecting every category disables the filter", (tester) async {
    final TransactionFilter? result = await toggle(
      tester,
      current: TransactionFilter(
        categories: .whitelist([categories.first.uuid]),
      ),
      chip: Symbols.category_rounded,
      item: categories.first.name,
    );

    expect(result, isNotNull);
    expect(result!.categories, isNull);
    expect(TransactionFilter.empty.calculateDifferentFieldCount(result), 0);
  });

  testWidgets("deselecting every tag disables the filter", (tester) async {
    final TransactionFilter? result = await toggle(
      tester,
      current: TransactionFilter(tags: .whitelist([tags.first.uuid])),
      chip: Symbols.style_rounded,
      item: tags.first.title,
    );

    expect(result, isNotNull);
    expect(result!.tags, isNull);
    expect(TransactionFilter.empty.calculateDifferentFieldCount(result), 0);
  });

  testWidgets("deselecting one of two categories keeps the other", (
    tester,
  ) async {
    final TransactionFilter? result = await toggle(
      tester,
      current: TransactionFilter(
        categories: .whitelist(
          categories.map((category) => category.uuid).toList(),
        ),
      ),
      chip: Symbols.category_rounded,
      item: categories.first.name,
    );

    expect(
      result?.categories,
      StringMultiFilter.whitelist([categories.last.uuid]),
    );
  });
}

Widget _testApp({
  required List<Category> categories,
  required List<TransactionTag> tags,
  required TransactionFilter current,
  required ValueChanged<TransactionFilter> onChanged,
}) {
  final Widget home = AccountsProvider(
    const [],
    child: CategoriesProvider(
      categories,
      child: TransactionTagsProvider(
        tags,
        child: Scaffold(
          body: DefaultTransactionsFilterHead(
            current: current,
            onChanged: onChanged,
          ),
        ),
      ),
    ),
  );

  return MaterialApp.router(
    theme: ThemeFactory(flowLights.schemes.first).materialTheme,
    localizationsDelegates: const [_TestLocalizationsDelegate()],
    routerConfig: GoRouter(
      routes: [GoRoute(path: "/", builder: (context, state) => home)],
    ),
  );
}

/// [FlowLocalizations.delegate] also syncs home widgets over a platform
/// channel, which isn't there in widget tests.
class _TestLocalizationsDelegate
    extends LocalizationsDelegate<FlowLocalizations> {
  const _TestLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<FlowLocalizations> load(Locale locale) =>
      SynchronousFuture(FlowLocalizations(locale));

  @override
  bool shouldReload(_TestLocalizationsDelegate old) => false;
}

class _MemoryPreferences extends Fake implements SharedPreferencesWithCache {
  final Map<String, Object> _values = {};

  @override
  Object? get(String key) => _values[key];

  @override
  bool? getBool(String key) => _values[key] as bool?;

  @override
  String? getString(String key) => _values[key] as String?;

  @override
  List<String>? getStringList(String key) => _values[key] as List<String>?;

  @override
  Future<void> setBool(String key, bool value) async => _values[key] = value;

  @override
  Future<void> setString(String key, String value) async =>
      _values[key] = value;

  @override
  Future<void> remove(String key) async => _values.remove(key);
}
