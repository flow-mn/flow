// Flow - A personal finance tracking app
//
// Copyright (C) 2024 Batmend Ganbaatar and authors of Flow

// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.

// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.

// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import "dart:async";
import "dart:io";
import "dart:ui";

import "package:flow/constants.dart";
import "package:flow/data/flow_icon.dart";
import "package:flow/data/prefs/date_format_preset.dart";
import "package:flow/entity/profile.dart";
import "package:flow/graceful_migrations.dart";
import "package:flow/l10n/flow_localizations.dart";
import "package:flow/logging.dart";
import "package:flow/objectbox.dart";
import "package:flow/objectbox/actions.dart";
import "package:flow/prefs/local_preferences.dart";
import "package:flow/providers/accounts_provider.dart";
import "package:flow/providers/categories_provider.dart";
import "package:flow/providers/transaction_tags_provider.dart";
import "package:flow/routes.dart";
import "package:flow/services/currency_registry.dart";
import "package:flow/services/exchange_rates.dart";
import "package:flow/services/in_app_purchase.dart";
import "package:flow/services/integrations/siri_pending.dart";
import "package:flow/services/local_auth.dart";
import "package:flow/services/navigation.dart";
import "package:flow/services/notifications.dart";
import "package:flow/services/recurring_transactions.dart";
import "package:flow/services/sync.dart";
import "package:flow/services/transactions.dart";
import "package:flow/services/unused_files.dart";
import "package:flow/services/user_preferences.dart";
import "package:flow/services/home_widgets.dart";
import "package:flow/theme/color_themes/registry.dart";
import "package:flow/theme/flow_color_scheme.dart";
import "package:flow/theme/theme.dart";
import "package:flow/utils/android/set_secure_window.dart";
import "package:flow/widgets/flow_themes.dart";
import "package:flow/widgets/general/flow_icon.dart";
import "package:flutter/material.dart";
import "package:flutter/scheduler.dart";
import "package:flutter/services.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:flutter_quill/flutter_quill.dart";
import "package:intl/intl.dart";
import "package:logging/logging.dart";
import "package:logging_appenders/logging_appenders.dart";
import "package:material_symbols_icons_flow/material_symbols_icons.dart";
import "package:moment_dart/moment_dart.dart";
import "package:package_info_plus/package_info_plus.dart";
import "package:path/path.dart" as path;
import "package:path_provider/path_provider.dart"
    show getApplicationSupportDirectory;
import "package:shake/shake.dart";
import "package:window_manager/window_manager.dart";

RotatingFileAppender? mainLogAppender;

void main() async {
  // File logs get shared for support, keep fine-grained details out of them
  Logger.root.level = flowDebugMode ? Level.ALL : Level.INFO;

  WidgetsFlutterBinding.ensureInitialized();

  if (flowDebugMode) {
    PrintAppender(formatter: ColorFormatter()).attachToLogger(Logger.root);
  }

  initializeFileLogger();

  FlutterError.onError = (FlutterErrorDetails details) {
    mainLogger.severe(
      "[Flutter Error] [${details.library ?? 'unknown'}]",
      details.exception,
      details.stack,
    );
  };

  if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
    startupLog.fine("Initializing window manager");
    await windowManager.ensureInitialized().catchError((error) {
      startupLog.severe("Failed to initialize window manager", error);
    });
  }

  initializePackageVersion();

  if (flowDebugMode) {
    FlowLocalizations.printMissingKeys();
  }

  NavigationService();

  startupLog.fine("Initializing ObjectBox database");

  /// [ObjectBox] MUST initialize before [LocalPreferences] because prefs
  /// access [ObjectBox] upon initialization.
  await ObjectBox.initialize();
  startupLog.fine("Initializing local preferences (shared prefs)");
  await LocalPreferences.initialize();

  /// Set `sortOrder` values if there are any unset (-1) values
  await ObjectBox().updateAccountOrderList(ignoreIfNoUnsetValue: true);
  startupLog.fine("Updating account order list");

  // Awaited so launch details are ready for HomePage
  await initializeNotifications();

  startupLog.fine("Clearing stale transactions from trash bin");
  unawaited(
    TransactionsService().clearStaleTrashBinEntries().catchError((error) {
      startupLog.severe("Failed to clear stale trash bin entries", error);
    }),
  );

  CurrencyRegistryService();

  if (Platform.isIOS) {
    startupLog.fine("Initializing TipService");
    unawaited(
      TipService().init().catchError((error) {
        startupLog.warning("Failed to initialize TipService", error);
      }),
    );
  }

  try {
    startupLog.fine("Initializing user preferences service");
    await UserPreferencesService().initialize();
  } catch (e) {
    startupLog.severe("Failed to initialize UserPreferencesService", e);
  }

  // Must run after [UserPreferencesService] has loaded from ObjectBox
  unawaited(
    TransitiveLocalPreferences().sessionPrivacyMode
        .set(UserPreferencesService().privacyModeUponLaunch)
        .catchError((error) {
          startupLog.warning("Failed to seed session privacy mode", error);
          return false;
        }),
  );

  // Depends on [UserPreferencesService] for the primary currency
  startupLog.fine("Initializing exchange rates service");
  ExchangeRatesService().init();

  // RecurringTransactionsService is intentionally NOT instantiated here.
  // Eager construction used to run _synchronizeAll() in the constructor,
  // racing with first-frame work. The first sync is now triggered from
  // FlowState.initState's post-frame callback (alongside migrations).

  if (Platform.isIOS || Platform.isAndroid) {
    Timer? homeWidgetsSyncDebounce;
    TransactionsService().addListener(() {
      homeWidgetsSyncDebounce?.cancel();
      homeWidgetsSyncDebounce = Timer(
        const Duration(milliseconds: 500),
        () => unawaited(HomeWidgets.syncAll()),
      );
    });
    HomeWidgets.watchForChanges();
  }

  try {
    Moment.minValue = DateTime(0);
    Moment.maxValue = DateTime(4000);
    Moment.minValueUtc = DateTime.utc(0);
    Moment.maxValueUtc = DateTime.utc(4000);
  } catch (e) {
    startupLog.warning("Failed to set Moment min/max values", e);
  }

  startupLog.fine("Finally telling Flutter to run the app widget");
  runApp(const Flow());

  // Auto backup may export and touch iCloud, keep it off the first frame
  SchedulerBinding.instance.addPostFrameCallback((_) async {
    // Must finish before the auto backup starts copying the same files
    try {
      startupLog.fine("Cleaning up unused files");
      await UnusedFilesService().cleanUpIfDue();
    } catch (e, stackTrace) {
      startupLog.severe("Failed to clean up unused files", e, stackTrace);
    }

    try {
      startupLog.fine("Initializing SyncService");
      SyncService();
    } catch (e, stackTrace) {
      startupLog.severe("Failed to initialize SyncService", e, stackTrace);
    }
  });
}

class Flow extends StatefulWidget {
  const Flow({super.key});

  @override
  State<Flow> createState() => FlowState();

  static FlowState of(BuildContext context) =>
      context.findAncestorStateOfType<FlowState>()!;
}

class FlowState extends State<Flow> {
  late final AppLifecycleListener _appLifeCycleListener;

  Locale _locale = FlowLocalizations.supportedLocales.first;
  DateFormatPreset _dateFormatPreset = .system;
  String? _primaryCurrency;
  ThemeMode _themeMode = ThemeMode.system;

  ThemeFactory _themeFactory = ThemeFactory.fromThemeName(null);

  ThemeMode get themeMode => _themeMode;

  late bool _tempLock;

  /// Blurs the app switcher snapshot on iOS while app lock is on.
  bool _obscured = false;

  bool get useDarkTheme => (_themeMode == ThemeMode.system
      ? (PlatformDispatcher.instance.platformBrightness == Brightness.dark)
      : (_themeMode == ThemeMode.dark));

  ShakeDetector? detector;

  /// Debounces `_synchronizePlannedNotifications` so a burst of
  /// `TransactionsService` updates (recurring catch-up, bulk import, etc.)
  /// coalesces into one `synchronizeNotifications` call instead of N
  /// overlapping `clearByType + reschedule` cycles that fight each other.
  Timer? _notificationsSyncDebounce;
  static const Duration _notificationsSyncDebounceWindow = Duration(
    milliseconds: 250,
  );

  @override
  void initState() {
    super.initState();

    _reloadLocale();
    _reloadTheme();

    UserPreferencesService().valueNotifier.addListener(_reloadTheme);
    UserPreferencesService().valueNotifier.addListener(_listenToShakes);
    UserPreferencesService().valueNotifier.addListener(_syncWidgets);
    UserPreferencesService().valueNotifier.addListener(_reloadDateFormat);

    ExchangeRatesService().exchangeRatesCache.addListener(_syncWidgets);

    LocalPreferences().localeOverride.addListener(_reloadLocale);
    UserPreferencesService().valueNotifier.addListener(_refreshExchangeRates);

    _tempLock = LocalPreferences().requireLocalAuth.get();

    LocalPreferences().requireLocalAuth.addListener(_syncSecureWindow);
    _syncSecureWindow();

    TransactionsService().addListener(_synchronizePlannedNotifications);

    if (ObjectBox().box<Profile>().count(limit: 1) == 0) {
      Profile.createDefaultProfile();
    }

    SchedulerBinding.instance.addPostFrameCallback((_) {
      migrateRemoveTitleFromUntitledTransactions();
      migratePrimaryCurrencyToDb();
      migrateThemePrefsToDb();
      migratePrivacyPreferencesToUserPreferences();
      migrateHomePendingTransactionsRange();
      unawaited(migrateSimpleIconsToSlug());
      unawaited(migrateSetupProfilePhoto());

      // Geo migration queries `extraTag: "hasExtension:..."`, which is only
      // populated by the extra-key indexing migration. Chain them so geo
      // doesn't run before its data dependency.
      unawaited(
        migrateExtraKeyIndexing().then((_) => migrateGeoExtensionToLocation()),
      );

      // First recurring-transactions sync; deferred to here so it doesn't
      // compete with startup work or first-frame rendering.
      unawaited(
        RecurringTransactionsService().synchronizeAll().catchError((error) {
          mainLogger.severe("First recurring-transactions sync failed", error);
        }),
      );

      unawaited(SiriPendingService().resolveSiriTransactions());
    });

    _tryUnlockTempLock();

    _listenToShakes();

    _appLifeCycleListener = AppLifecycleListener(
      onInactive: () {
        _obscure();
        _tryTempLock();
      },
      onHide: () {
        _obscure();
        _tryTempLock();
      },
      onResume: () {
        _unobscure();
      },
      onShow: () {
        if (!mounted) return;
        _tryUnlockTempLock();
        unawaited(SiriPendingService().resolveSiriTransactions());
        if (LocalAuthService.platformSupported &&
            LocalPreferences().requireLocalAuthOnBlur.get()) {
          _tempLock = true;
          setState(() {});
        }
      },
    );
  }

  @override
  void dispose() {
    LocalPreferences().localeOverride.removeListener(_reloadLocale);
    LocalPreferences().requireLocalAuth.removeListener(_syncSecureWindow);
    UserPreferencesService().valueNotifier.removeListener(
      _refreshExchangeRates,
    );
    UserPreferencesService().valueNotifier.removeListener(_reloadTheme);
    UserPreferencesService().valueNotifier.removeListener(_listenToShakes);
    UserPreferencesService().valueNotifier.removeListener(_syncWidgets);
    UserPreferencesService().valueNotifier.removeListener(_reloadDateFormat);

    ExchangeRatesService().exchangeRatesCache.removeListener(_syncWidgets);

    TransactionsService().removeListener(_synchronizePlannedNotifications);
    _notificationsSyncDebounce?.cancel();

    _appLifeCycleListener.dispose();

    _stopListeningToShakes();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => "appName".t(context),
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        if (flowDebugMode || Platform.isIOS)
          GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        FlowLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
      supportedLocales: FlowLocalizations.supportedLocales,
      locale: _locale,
      routerConfig: router,
      theme: _themeFactory.materialTheme,
      themeMode: _themeMode,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return AccountsProviderScope(
          child: CategoriesProviderScope(
            child: TransactionTagsProviderScope(
              child: FlowThemes(
                child: GestureDetector(
                  behavior: _tempLock
                      ? HitTestBehavior.opaque
                      : HitTestBehavior.deferToChild,
                  onTap: _tryUnlockTempLock,
                  child: IgnorePointer(
                    ignoring: _tempLock,
                    child: Stack(
                      children: [
                        ExcludeFocus(
                          excluding: _tempLock,
                          child: ExcludeSemantics(
                            excluding: _tempLock,
                            child: child ?? Container(),
                          ),
                        ),
                        if (_tempLock || _obscured)
                          Positioned.fill(
                            child: BackdropFilter(
                              filter: ImageFilter.blur(
                                sigmaX: 8.0,
                                sigmaY: 8.0,
                              ),
                              child: SizedBox.expand(
                                child: Center(
                                  child: Semantics(
                                    label: "general.unlockToOpen".t(context),
                                    child: FlowIcon(
                                      FlowIconData.icon(Symbols.lock_rounded),
                                      size: 80.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _stopListeningToShakes() {
    mainLogger.fine(
      "Stopping shake detection privacy mode (${detector != null})",
    );
    detector?.stopListening();
    detector = null;
  }

  void _listenToShakes() {
    _stopListeningToShakes();

    if (!UserPreferencesService().privacyModeUponShaking) {
      return;
    }

    if (!(Platform.isAndroid || Platform.isIOS)) {
      return;
    }

    mainLogger.fine("Starting shake detection privacy mode");

    detector = ShakeDetector.autoStart(
      onPhoneShake: (_) {
        TransitiveLocalPreferences().sessionPrivacyMode.set(true);
        if (LocalPreferences().enableHapticFeedback.get()) {
          HapticFeedback.mediumImpact();
        }
      },
    );
  }

  void _reloadTheme() {
    final String? themeName = UserPreferencesService().value.themeName;

    if (_themeFactory.flowColorScheme.name == themeName) {
      return;
    }

    if (validateThemeName(themeName)) {
      themeLogger.info("Reloading $themeName");

      FlowColorScheme theme = getTheme(themeName, preferDark: useDarkTheme);

      setState(() {
        _themeMode = theme.mode;
        _themeFactory = ThemeFactory(theme);
      });
    } else {
      themeLogger.warning(
        "Invalid theme name: $themeName, falling back to null",
      );
    }
  }

  void _reloadLocale() {
    final List<Locale> systemLocales =
        WidgetsBinding.instance.platformDispatcher.locales;

    final List<Locale> favorableLocales = systemLocales
        .where(
          (locale) => FlowLocalizations.supportedLocales.any(
            (flowSupportedLocalization) =>
                flowSupportedLocalization.languageCode == locale.languageCode,
          ),
        )
        // The script says which Chinese it is, the region may be anything
        .map(
          (locale) => switch ((locale.languageCode, locale.scriptCode)) {
            ("zh", "Hant") => const Locale("zh", "TW"),
            ("zh", "Hans") => const Locale("zh", "CN"),
            _ => locale,
          },
        )
        .toList();

    final Locale overriddenLocale =
        LocalPreferences().localeOverride.value ??
        favorableLocales.firstOrNull ??
        _locale;

    _locale = Locale(
      overriddenLocale.languageCode,
      overriddenLocale.countryCode,
    );

    mainLogger.fine("Setting locale to ${_locale.code}");

    final MomentLocalization newMomentLocalization =
        MomentLocalizations.byLocale(overriddenLocale.code) ??
        MomentLocalizations.byLanguage(
          overriddenLocale.languageCode.toLowerCase(),
        ) ??
        MomentLocalizations.enUS();

    mainLogger.fine(
      "Setting moment_dart localization to ${newMomentLocalization.locale}",
    );

    _dateFormatPreset = UserPreferencesService().dateFormatPreset;

    Moment.setGlobalLocalization(
      _dateFormatPreset.apply(newMomentLocalization),
    );

    Intl.defaultLocale = overriddenLocale.code;

    setState(() {});
  }

  void _reloadDateFormat() {
    final DateFormatPreset dateFormatPreset =
        UserPreferencesService().dateFormatPreset;

    if (_dateFormatPreset == dateFormatPreset) return;

    _dateFormatPreset = dateFormatPreset;

    mainLogger.fine("Setting date format preset to ${dateFormatPreset.value}");

    Moment.setGlobalLocalization(
      dateFormatPreset.apply(Moment.defaultLocalization),
    );

    setState(() {});
  }

  void _refreshExchangeRates() {
    final String primaryCurrency = UserPreferencesService().primaryCurrency;

    if (_primaryCurrency == primaryCurrency) return;

    _primaryCurrency = primaryCurrency;

    ExchangeRatesService().tryFetchRates(primaryCurrency);
  }

  void _syncWidgets() {
    HomeWidgets.syncAll();
  }

  void _synchronizePlannedNotifications() {
    _notificationsSyncDebounce?.cancel();
    _notificationsSyncDebounce = Timer(_notificationsSyncDebounceWindow, () {
      TransactionsService().synchronizeNotifications().catchError((error) {
        startupLog.severe("Failed to synchronize notifications", error);
      });
    });
  }

  void _tryTempLock() {
    if (!LocalAuthService.platformSupported) return;
    if (!LocalPreferences().requireLocalAuthOnBlur.get()) return;

    setState(() {
      _tempLock = true;
    });
  }

  void _syncSecureWindow() =>
      unawaited(setSecureWindow(LocalPreferences().requireLocalAuth.get()));

  void _obscure() {
    if (!Platform.isIOS || _obscured) return;
    if (!LocalPreferences().requireLocalAuth.get()) return;

    setState(() {
      _obscured = true;
    });
  }

  void _unobscure() {
    if (!_obscured) return;

    setState(() {
      _obscured = false;
    });
  }

  void _tryUnlockTempLock() async {
    if (!_tempLock) return;

    try {
      await LocalAuthService.initialize();
      // Only skip the lock when the device has no passcode or biometrics
      if (!LocalAuthService.available || !LocalAuthService.platformSupported) {
        _tempLock = false;
      }
      if (!_tempLock) {
        mainLogger.fine("Ignoring local auth initialization");
        if (mounted) {
          setState(() {});
        }
        return;
      }
      final authenticated = await LocalAuthService().authenticate();
      _tempLock = !authenticated;

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      mainLogger.severe("Failed to initialize LocalAuthService", e);
    }
  }
}

void initializeFileLogger() async {
  try {
    final Directory supportDirectory = await getApplicationSupportDirectory();

    try {
      final String logsDir = path.join(supportDirectory.path, "logs");
      Directory(logsDir).createSync(recursive: true);
      mainLogAppender = RotatingFileAppender(
        baseFilePath: path.join(
          logsDir,
          flowDebugMode ? "flow_debug.log" : "flow.log",
        ),
        rotateAtSizeBytes: 2 * 1024 * 1024,
        keepRotateCount: 5,
      )..attachToLogger(Logger.root);
    } catch (e) {
      startupLog.severe("Failed to initialize log file appender", e);
    }
  } catch (e) {
    startupLog.severe("Failed to get application support directory", e);
  }
}

void initializePackageVersion() async {
  try {
    const String debugBuildSuffix = debugBuild ? " (dev)" : "";

    final value = await PackageInfo.fromPlatform();
    appVersion = "${value.version}+${value.buildNumber}$debugBuildSuffix";
    downloadedFrom = value.installerStore;

    startupLog.fine("Loaded package info");
    startupLog.fine("App version: $appVersion");
    startupLog.fine("Store: ${value.installerStore}");
  } catch (e) {
    startupLog.warning("An error was occurred while fetching app version", e);
  }
}

Future<void> initializeNotifications() async {
  assert(LocalPreferences().runtimeType == LocalPreferences);

  try {
    await NotificationsService().initialize().timeout(
      const Duration(seconds: 5),
    );
  } catch (error) {
    startupLog.severe("Failed to initialize notifications", error);
    return;
  }

  unawaited(
    TransactionsService().synchronizeNotifications().catchError((error) {
      startupLog.severe("Failed to synchronize notifications", error);
    }),
  );

  if (UserPreferencesService().remindDailyAt case Duration requireRemindAt) {
    startupLog.info(
      "Scheduling daily reminder notifications at ${requireRemindAt.inMinutes} minutes past midnight",
    );
    unawaited(
      NotificationsService().scheduleDailyReminders(requireRemindAt).catchError(
        (error) {
          startupLog.severe(
            "Failed to schedule daily reminder notifications",
            error,
          );
        },
      ),
    );
  } else {
    startupLog.fine("No daily reminder set, skipping scheduling");
  }
}
