import "package:flow/entity/account.dart";
import "package:flow/entity/category.dart";
import "package:flow/l10n/flow_localizations.dart";
import "package:flow/prefs/local_preferences.dart";
import "package:flow/providers/accounts_provider.dart";
import "package:flow/providers/categories_provider.dart";
import "package:flow/providers/transaction_tags_provider.dart";
import "package:flow/theme/color_themes/registry.dart";
import "package:flow/theme/theme.dart";
import "package:flutter/foundation.dart" hide Category;
import "package:flutter/material.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:go_router/go_router.dart";
import "package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart";
import "package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart";

/// Needs ObjectBox to be initialized first.
Future<void> initializeTestPreferences() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();

  await LocalPreferences.initialize();
}

Widget flowTestApp({
  required List<Account> accounts,
  required List<Category> categories,
  required List<RouteBase> routes,
  Locale? locale,
}) => AccountsProvider(
  accounts,
  child: CategoriesProvider(
    categories,
    child: TransactionTagsProvider(
      const [],
      child: MaterialApp.router(
        theme: ThemeFactory(flowLights.schemes.first).materialTheme,
        locale: locale,
        supportedLocales: FlowLocalizations.supportedLocales,
        localizationsDelegates: const [
          _TestLocalizationsDelegate(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        routerConfig: GoRouter(routes: routes),
      ),
    ),
  ),
);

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
