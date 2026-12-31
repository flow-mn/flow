# To-do

- Build iOS with Xcode 27 before April 2027. From then on App Store Connect
  refuses uploads built with an older SDK. `deploy-ios-builds.yaml` runs on
  `macos-26`, which has Xcode 26.
- Localize the iOS widget picker names and descriptions. They are hardcoded
  English in `ios/Flow Widgets/*.swift` (`configurationDisplayName` /
  `description`), while Android has Mongolian and Polish. The iOS names also
  drift from Android's ("Budget" vs "Flow Budget", "View your monthly
  income…" vs "This month's income and expenses at a glance.").
- Move from `package:flutter/material.dart` to `package:material_ui`. Newer
  packages look for its `MaterialApp` and `Theme`: with `go_router` 18 pages
  lose their transitions, and `flutter_slidable` 5 doesn't see the app's theme.
  They are held at 17 and 4 until then.
- `window_manager` is held at 0.5. Later versions run on a new native core
  (`nativeapi`), so try the macOS and Linux windows by hand when upgrading.
- The transaction filter's badge counts a type or currency filter with nothing
  selected as active, because `calculateDifferentFieldCount` treats an empty
  list and `null` as different.
- Transactions without a category can't be listed. Deselecting every category in
  the filter used to show them, until #796 made that turn the filter off. A "No
  category" row in the category filter would bring it back. In
  `TransactionFilter`, an empty category list still means "no category".
- Reminders for planned transactions show the amount in the notification
  (`lib/services/notifications.dart`), even with "Mask numbers at startup" or
  app lock on. Home screen widgets hide amounts in both cases.
