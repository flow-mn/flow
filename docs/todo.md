# To-do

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
- Flow opens in Mongolian on phones set to a language it doesn't have, because
  `_locale` in `lib/main.dart` starts as the first supported locale. English is
  probably the better fallback, unless this is on purpose.
