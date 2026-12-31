# Changelog

## 0.27.0

### Features

* New Net worth home screen widget: your total balance, its change over the
  last 30 days, and a trend line (Android and iOS), [#785](https://github.com/flow-mn/flow/pull/785) by [@PawiX25](https://github.com/PawiX25)
* Android widget picker now shows a preview of every home screen widget,
  [#783](https://github.com/flow-mn/flow/pull/783) by [@PawiX25](https://github.com/PawiX25)
* Picking a suggested title now also fills in the category you last used with
  it, unless you've already picked one or chosen "No category". You can turn it
  off in Preferences > Transaction Entry, [#775](https://github.com/flow-mn/flow/issues/775)
* Title suggestions can be turned off in Preferences > Transaction Entry,
  [#793](https://github.com/flow-mn/flow/issues/793)
* Long-press a transaction to start selecting multiple. In lists where holding
  also moves a transaction to another date, let go without dragging to select,
  [#800](https://github.com/flow-mn/flow/issues/800)
* Transactions with file attachments now have a small icon in lists,
  [#802](https://github.com/flow-mn/flow/issues/802)

### Changes

* Home screen widgets now have names and descriptions in the Android widget
  picker, and default to their intended size on Android 12+, [#779](https://github.com/flow-mn/flow/pull/779) by [@PawiX25](https://github.com/PawiX25)
* Android widget names and descriptions are now in Mongolian and Polish
* Messages at the top of the screen can now be dismissed by swiping up, not just
  sideways
* "Delete unused files" now also deletes icon images that are no longer in use,
  and runs by itself once a week, [#801](https://github.com/flow-mn/flow/issues/801)
* Backups no longer include icon images that aren't in use
* `flow-mn` links that add multiple transactions now treat the ones without a
  `type` as expenses, like links that add a single one

### Fixes

* Fixed the Summary home screen widget cutting off long amounts, [#781](https://github.com/flow-mn/flow/pull/781)
  by [@PawiX25](https://github.com/PawiX25)
* Fixed the "Two Actions (Last)" home screen widget not updating after
  reordering quick-add buttons, [#777](https://github.com/flow-mn/flow/pull/777) by [@PawiX25](https://github.com/PawiX25)
* Privacy mode now also hides amounts in the budget alert and recommendations,
  income and expense totals of accounts, categories and recurring transactions,
  and when you tap or hold the net worth chart, spending calendar and spending
  map
* Privacy mode now works in Persian, where it didn't hide anything, including on
  home screen widgets
* Turning on privacy mode while an insight is open now hides its amounts too
* Privacy mode no longer hides the amount you're typing in for a budget or a
  credit limit, or the sample in Preferences > Money formatting
* [iOS] "Record a Transaction" in Shortcuts works again while the iPhone is
  locked, so Wallet automations no longer wait for a tap, [#803](https://github.com/flow-mn/flow/issues/803)
* Expenses added with a `flow-mn` link that has `type=expense` or a negative
  amount are no longer saved as income
* Importing or restoring a backup no longer freezes at times while erasing the
  current data
* The photo you pick during setup is now used as your profile picture. If you
  picked one before, it shows up now, unless you've set another one since
* Picking a new image for an icon and leaving without saving no longer breaks
  the current icon
* Wrapped no longer says "this month" when another period, such as a year, is
  selected
* Deselecting every category or tag in the transaction filter now turns that
  filter off, [#796](https://github.com/flow-mn/flow/issues/796)
* CSV import keeps text that looks like a number as it is: a title like "007" no
  longer turns into "7", and a time like 13.30 is no longer read as 13:03
* Flow now opens in English, not Mongolian, when it isn't translated to your
  device's language. You can still pick Mongolian in Preferences > Language
* The language picker now marks the language in use
* iOS now also lists Czech, Polish, Belarusian, Persian and Chinese among Flow's
  languages
* Flow now opens in the right Chinese, Simplified or Traditional, whatever
  region your device is set to
* Moving a transaction past either end of the list no longer leaves it stuck
  there
* Dragging an account or a transaction entry step down no longer leaves it one
  place too high
* Importing a file from `/tmp` on Linux no longer deletes it

## 0.26.0

### Features

* Transactions can now be in any currency, regardless of the account's
  currency. Tap the currency symbol when entering an amount. Flow converts it
  using the latest rates, or asks you for the charged amount, closes [#501](https://github.com/flow-mn/flow/issues/501)
* Backups can now be restored right from Backup history
* Moving a transaction to the trash bin, or dragging it to another date, now
  shows an undo button
* Setup now suggests a primary currency based on your region

### Changes

* Calculator now uses exact decimal math, and rounds results to the
  currency's decimals, closes [#768](https://github.com/flow-mn/flow/issues/768)
* Notification permission is now asked when you turn on a reminder, or save
  your first planned transaction, instead of at startup
* App lock now always accepts your device passcode as a fallback
* App lock now hides Flow in the app switcher
* Notifications no longer show their content on the lock screen
* Home screen widgets now hide amounts in privacy mode, or when app lock is on
* Automatic backups now keep the last 5 backups
* Backup preferences now show when the last backup was made, and that
  automatic backups stay on your device
* Import now shows the backup's date, and what will be replaced before
  continuing
* Account page now shows the balance as its headline
* Stats now warn you when exchange rates are missing, and hide Map and Budget
  until you use them
* Name is now optional in setup
* Faster startup, and faster saving with many transactions
* Improved screen reader labels, contrast, and right-to-left layouts

### Fixes

* Fixed automatic backups being uploaded to iCloud while iCloud sync is off
* Fixed backup files being able to write outside Flow's folder when imported
* Fixed cancelling account deletion closing the edit page
* Fixed opening a deleted transaction crashing the page
* Fixed cross-currency transfers showing rates like "1 ₮ = $0.00"
* Fixed transactions with 0 amount being saved without asking
* Fixed Wrapped showing amounts in privacy mode
* Fixed a late GPS fix overwriting the location you picked

## 0.25.0

### Features

* Transactions in a foreign currency now show an approximate amount in your
  primary currency (e.g., "≈ R$25"). Can be turned off in Money formatting,
  closes [#760](https://github.com/flow-mn/flow/issues/760)
* Added date format preference, and an option to show exact dates in list
  headers, [#761](https://github.com/flow-mn/flow/issues/761)
* Categories/accounts stats now open as a ranked list with share bars,
  [#761](https://github.com/flow-mn/flow/issues/761)
* Added "Worth knowing" to the stats tab: on-device observations like spending
  spikes, unusual categories, and charges that look recurring, closes
  [#761](https://github.com/flow-mn/flow/issues/761)
* Added an option to hide zero decimals (e.g., "$3" instead of "$3.00") in
  Money formatting
* Recurring transactions can now have a varying amount (e.g., utility bills).
  They're added as pending with an estimate, and ask for the actual amount
  when you confirm. "Worth knowing" suggests these too

### Changes

* Reorganized preferences
* Pie chart now uses category colors, shows the total, and opens the category
  when you tap a selected slice again
* Updated icons: Material Symbols 4.2960.0 and Simple Icons (brand icons)
  16.23.0
* iOS 15 or later is now required

### Fixes

* Fixed exchange rates being fetched for the wrong currency at startup, and
  not refreshing after changing the primary currency
* Fixed "Mask numbers at startup" not working
* Fixed recurring transactions not being set up when saved with the default
  recurrence
* Fixed recurring transactions repeating on the wrong day after changing the
  start date
* Fixed recurring start date not going earlier than the transaction date. It
  now moves the transaction date with it
* Fixed transfers losing their location and attachments after editing
* Fixed brand icons in tags and old backups showing the wrong brand

## 0.24.1

### Fixes

* Fixed new transaction button not working when accessibility services (e.g.
  TalkBack) are enabled
* Fixed new transaction menu closing on small finger movements
* Fixed Traditional Chinese (Taiwan) translations, [#758](https://github.com/flow-mn/flow/pull/758) by [@olivertzeng](https://github.com/olivertzeng)

## 0.24.0

### Features

* Added budgets

### Changes

* Renewing budgets no longer overwrite the period that just ended, so past
  periods stay viewable.

## 0.23.2

### Fixes

* Fixed stats tab may be out of sync

### Changes

* Location picker now features a "current location" button
* Added "Tip the creator" in-app purchase for iOS

## 0.23.1

### Fixes

* Fixed selecting icons

## 0.23.0

### New features

* Added Traditional Chinese (Taiwan) localizations
* Revamped the stats tab, and added insights

## 0.22.0

### New features

* Now it's possible to multi-select transactions and perform bulk actions.
  Click on the leading (account/category icon) to start multi-selecting.
* Nearby tag suggestions now also consider your current device location, not
  just the transaction's saved location, closes [#719](https://github.com/flow-mn/flow/pull/719)

### Fixes

* Optimizations, and potential race-condition fixes, so you shall expect some
  stability improvements.

## 0.21.0

Special thanks to [@PawiX25](https://github.com/PawiX25) for the new widget!

### New features

* Added summary home screen widget showing monthly income and expenses by [@PawiX25](https://github.com/PawiX25)
* Now we support plurals in the localization, [#707](https://github.com/flow-mn/flow/pull/707) by [@PawiX25](https://github.com/PawiX25)

### Fixes

* [Android] Two Entry Last now shows the correct buttons, fixed by [@PawiX25](https://github.com/PawiX25)
* Other UX/QoL fixes by [@PawiX25](https://github.com/PawiX25)

## 0.20.0

### New features

* Added Polish, and Belarusian localizations
* Added list view for Stats > Category page

### Changes

* [iOS] Now it's possible to record incomes from Shortcuts.
* [iOS] Translated texts in Shortcuts dialogs.
* TransactionProgrammableObject now enforces amount's sign if it's
  expense or income.

### Fixes

* In home tab, account selection "Clear selection" now works.
* Preferences > Money Formatting's Custom Formatting now works

## 0.19.6

### Changes

* New transaction button animation no longer jumps

## 0.19.5

### Fixes

* In the setup screen, iCloud backups option now always shows up on iOS/macOS
  devices
* Fixed smart search, transaction type filter not working on home page
* Fixed Eny integration not working in some scenarios

### Changes

* iOS Shortcut inputs are now trimmed (removes leading and trailing whitespace)
  for better consistency

## 0.19.4

### Fixes

* Fixed duplicating transfers reversed their accounts
* Fixed home page pending transactions not showing, closes [#681](https://github.com/flow-mn/flow/issues/681)

### Changes

* Added an optional `transaction date` field to Shortcut action (iOS)

## 0.19.3

### Fixes

* Siri/Eny Account exact match name now works, and is case insensitive
* Fixed pending transactions were duplicated

### Changes

* **Automation**: Exact match for account and category is no longer case-sensitive

## 0.19.2

### Fixes

* Past pending transactions now always show up to avoid missing payments

### Changes

* Renovated multi account/category sheets
* Now all fields of iOS Shortcuts are optional, except `Amount`

## 0.19.1

### Changes

* Now it's possible to create category while adding a transaction, credits to [@r4khul](https://github.com/r4khul)

### Fixes

* Fixed "Add an expense" Siri Shortcut struggling with non-US formatted numbers
* Other minor fixes

## 0.19.0

### New features

* Added a Siri integration (intent), fix [#657](https://github.com/flow-mn/flow/issues/657)
* Persian (Iran) support thanks to @arefbhrn[https://github.com/arefbhrn]
* Location tags are suggested if you're within 50m of the tag. Requires location
  to be enabled. Closes [#648](https://github.com/flow-mn/flow/issues/648)
* Now it's possible to duplicate transfers

### Changes

* Added an option to show/hide external source (Eny, Siri) in transactions
* Enhanced home tab pending transactions timeframe options, closes [#666](https://github.com/flow-mn/flow/issues/666)
* Home tab pending transaction group now shows sum and count of transactions

### Fixes

* Action arrows are now correctly displayed in RTL languages (Arabic, Persian)
  IDK why it was flipped, probably Flutter update did something.

## 0.18.2

### Fixes

* Fixed Eny itemized categories
* Home tab income/expense no longer includes pending transactions
* Enchanced pasting number into amount input
* Cryptos now show more decimal places. Closes [#652](https://github.com/flow-mn/flow/issues/652)

### Changes

* Transactions added from Eny that have older transaction date (6h)
  will be added as a pending transaction
* Simplified stats tab average income/expense calculation
* Added a description about missing alarm permission required for settings
  reminders. Closes [#647](https://github.com/flow-mn/flow/issues/647)
* Minor UI enhancements

### New features

* Now you can configure Eny transactions to be added as "pending". Transactions
  that have **transaction date** older than 6 hours is always set as "pending"
* Now you can enable "shake to mask", which turns on masking upon shaking device

## 0.18.1

### Fixes

* Fixed you weren't able to connect Eny. Goofed big time :P

## 0.18.0

### New features

* Now you can scan receipts with Eny (beta)

## 0.17.0

### New features

* Now you can configure transaction entry flows
* Added more fields to programmable object.
* Now you can import multiple transactions at once with [programmable URL](./README.md#adding-multiple-transactions)
* Now there's a concept of primary accounts, closes [#624](https://github.com/flow-mn/flow/issues/624)

## 0.16.6

### New features

* Now you can select categories when exporting PDFs
* New theme: Monochrome for those who resemble Wednesday

### Fixes

* Android widget now opens the app (I'm really sorry, it was working when I tested)

## 0.16.5

### New features

* Now we have our initial widget for Android, yey!
* Home widgets now respects the Button Order settings.
* Long-pressing on a date will prompt you to create a new transaction,
  closes [#617](https://github.com/flow-mn/flow/issues/617)

### Fixes

* Text selection is now transparent in the markdown editor

## 0.16.4

### New features

* Now we have a very basic iOS widget, which I plan to improve later, part of
  [#411](https://github.com/flow-mn/flow/issues/411)
* Now you can search accounts in the accounts tab if you have more than
  4 accounts, closes [#607](https://github.com/flow-mn/flow/issues/607)

### Fixes

* Fixed setup preset accounts always having USD currency thanks to Duluu
* Fixed long text getting clipped in home screen actionable reminders [#608](https://github.com/flow-mn/flow/issues/608)
* Other minor fixes, UX/QoL improvements;

## 0.16.3

### New features

* We have a better editor for the notes/description now, yayy. Closes [#323](https://github.com/flow-mn/flow/issues/323)
* Added Czech language support thanks to **Miloš Koliáš** through email.
* Added Flow to the home page.

### Fixes

* Fixed opening external links on Android, closes [#600](https://github.com/flow-mn/flow/issues/600)
* Other UX/QoL fixes and improvements

## 0.16.2

### New features

* Now you can paste copied images, or image urls when choosing image icons for
  accounts/categories/tags. Download images from the internet will require
  internet. Duh.

### Changes

* Now selecting tags doesn't require you to click "Done" in the transaction page.
* When you create a new tag in the transaction page, it'll be selected automatically

### Fixes

* Small QoL fixes regarding modal bottom sheets
* Fixed translation for attachment/pending filters
* [iOS] Fixed "Take a photo" option when attaching files in iOS/iPadOS

## 0.16.1

* Exactly same as 0.16.0

## 0.16.0

### New features

* Pdf summary now shows summary for the report duration
* Added transaction tags, closes [#568](https://github.com/flow-mn/flow/issues/568)
* Now you can set colors for tags, accounts, and categories.
* Now you can set N occurences for recurring transactions, closes [#536](https://github.com/flow-mn/flow/issues/536)
* Now you can customize arrow/color of comparisions, closes [#546](https://github.com/flow-mn/flow/issues/546)
* Now you can attach files to transactions, closes [#517](https://github.com/flow-mn/flow/issues/517)
* Now you can programmatically open new transaction page with prefilled fields with `flow-mn` uri scheme
  * Example for creating $300 transaction in an USD account:

    `flow-mn:/transaction/new?amount=300&fromAccountUuid=2627442e-b741-4ab7-93a8-d82178007519`
  * All fields are passed by uri query params
  * To retrieve the account id, use json export
  * For valid fields, see [schema](./schemas/20250919-transaction-programmable-object.json)

### Fixes

* Fixed PDF range date were relative.
* Fixed it was impossible to edit the category/account of an existing
  transaction in some scenarios
* Single character/emoji Flow Icons are vertically centered (way better than before at least)

### Changes

* Added slight shadow to the navbar for distinction
* Some pages now scroll behind the system navbar
* Reorganized profile tab to account for upcoming changes

## 0.15.0

### New features

* Now supports backups to iCloud.
  * DISCLAIMER: This is not syncing. It will not sync across your devices.
* Now supports following cryptocurrencies: BTC, ETH, USDT, XRP, BNB, SOL, USDC, DOGE, ADA, BCH, AVAX, TON, SHIB, LTC,
  HBAR, XMR, DAI, DOT, UNI, PEPE, AAVE, APT, OKB, NEAR, ICP, CRO, ETC

### Fixes

* Now has more loose parsing for Ivy Wallet CSV option, closes [#547](https://github.com/flow-mn/flow/issues/547)

## 0.14.5

### New features

* Now you can export transactions history in PDF format. Closes [#516](https://github.com/flow-mn/flow/issues/516)

### Changes and improvements

* Range selector now remembers the last value, closes [#542](https://github.com/flow-mn/flow/issues/542)
* No longer shows year 4000 in some places in transaction page :O

### Fixes

* Transaction reminder text no longer reverses the ago/in.

## 0.14.4

### New features

* Now you can filter transactions by type in the home tab
* Added support for Spanish and Russian (Thanks to Gemini Pro 2.5)

### Changes and improvements

* Primary currency, and transaction button orders now persists with backups.
* Exports now run in a different [Isolate](https://dart.dev/language/isolates)

## 0.14.3

* Fixed permenantly deleting a part of transfer transaction from the trash bin
  would result in a stale transaction, that is unable to be opened
* Now you can customize money formats. Closes [#179](https://github.com/flow-mn/flow/issues/179)
* German language support thanks to [@MarkusWangler](https://github.com/MarkusWangler)

## 0.14.2

### New features

* Now you can import from Ivy Wallet, closes [#477](https://github.com/flow-mn/flow/issues/477)
* Now you can choose to auto-lock the app when switching to different app, closes [#450](https://github.com/flow-mn/flow/issues/450)
* Now you can assign types to accounts. This is part of an upcoming feature, [#464](https://github.com/flow-mn/flow/issues/464)

### Fixes

* Fixed some preferences weren't toggling, and not getting included in the backups
* Transaction title input placeholder no longer looks like a real title
* Fixed recurring transactions weren't generating new transactions in some scenarios, special thanks to @abelood on Discord
* Now you can slide transaction list tile even if they don't have any action
* You can no longer slide multiple list tiles on home tab
* Pending transactions now respects "Show on home" option when the current date
  is part of the filter (e.g., This month, Last 30 days, this *, etc...)

## 0.14.1

### Fixes

* Arabic ordinal numbers are somewhat fixed (Please help if you can <https://github.com/sadespresso/moment_dart/issues/47>)
* Fixed early reminder date estimate was incorrect
* Fixed some place were misleadingly showing missing exchange rates when offline
* You can no longer confirm a deleted transaction
* Overall polishments
* Improved markdown editor UX, fixed keyboard was covering the text area, closes [#493](https://github.com/flow-mn/flow/issues/493)

## 0.14.0

### New features

* Added list of contributors, closes [#448](https://github.com/flow-mn/flow/issues/448)
* Date and time are now in Arabic when the language is set to Arabic, thanks to [Ultrate](https://github.com/Ultrate)
* Now you can do recurring transactions, closes [#59](https://github.com/flow-mn/flow/issues/59)

### Changes & Improvements

* Backup files naming convention has changed (to comply with upcoming iCloud Drive file name requirements)
* Added "Recommend Flow" button
* Title suggestion now considers recency of a transaction
* Improved RTL support in certain parts of the UI. Feel free to report more issues regarding RTL
* Transfer transactions now shows account balance
* Home page default filter now shows transactions of the current month rather than last 30 days'
* Some transactions page now has time range filter (transactions pages for deleted, pending, account, etc.)

### Fixes

* Fixed `Categories page` add from preset buttons were squashed on smaller screens
* `Add category from presets` page no longer show presets with same name as any of your existing categories

## 0.13.1

### Changes & Improvements

* Now you can customize some aspects of transaction list item
* Money formatting preferences page will now show an example
* Now you can add category presets after the setup, closes [#104](https://github.com/flow-mn/flow/issues/104)
  * Also added few more presets

### Fixes

* Minor UI fixes

## 0.13.0

### New features

* Arabic language support thanks to [@Ultrate](https://github.com/Ultrate)
* Now you can transfer between accounts of different currency. Closes [#400](https://github.com/flow-mn/flow/issues/400)
* Now you can long press and drag to change transaction date, closes [#346](https://github.com/flow-mn/flow/issues/346)
* Now you can import from CSVs. (This doesn't support multi-currency transactions for the same account)
  * See template on Google Sheets: <https://docs.google.com/spreadsheets/d/1wxdJ1T8PSvzayxvGs7bVyqQ9Zu0DPQ1YwiBLy1FluqE/edit?usp=sharing>

    The template cells will turn red if you provide incorrect datetime format
* Now you can set up "Auto-backup". Defaults to every 72 hour.

  IMPORTANT: Backups are made only when you open the app! And you have to save
  them manually
* Now Flow asks you to:
  * Save the latest auto-backup if you haven't. This doesn't get dismissed until
    you save the latest backup
  * Rate the app every 75 days (this can be disabled by the system on iOS and macOS)
  * Give a star on GitHub every 120 days

### Fixes

* Fixed notifications wasn't working on Android 14 (maybe 13 also, and potentially all androids... hehe)
* Account tab total income/expense no longer includes deleted transactions
* Early reminders now work correctly
* "Save backup" now saves files into "Downloads" folder on desktop (macOS, Linux, and Windows), closes [#326](https://github.com/flow-mn/flow/issues/326)
* Category card in categories page now shows current month flow (used to show all-time)
* Importing no longer results in outdated data in some part of the interface
* Home tab now updates after fetching the exchange rates
* Exchange rate missing warning no longer incorrectly show for those who use only one currency

### Changes and improvements

* Launching Flow from a notification now opens the relevant page if available
* CSV no longer includes deleted transactions
* CSV now includes ISO 8601 format transaction date
* UX enhancements regarding setup flow
* Profile tab now shows pending and deleted transactions
* Added an option show category name for untitled transactions, closes [#416](https://github.com/flow-mn/flow/issues/416)

## Beta 0.12.2

### Fixes

* Fixed some Android devices were unable to open the app

### Notice

If you were **unable to open the app** in the previous update (0.12.1),
please do the following. Non-android users, and those who didn't suffer from the
problem can ignore this.

* You will be greeted with a setup page. This is fine, you can proceed,
  or close the app and reopen. Your data shouldn't be affected by this.
* You can backup your data now if you want
* Please reconfigure your preferences. You may see your theme, money formatting
  and/or other preference you've set disappeared.

## Beta 0.12.1

### New features

* Now you can setup daily reminders, so you won't forget to track your expenses
* Added French (fr_FR), it's totally AI generated, but it'll help me cuz I'm trying to learn french
* Added App lock in response to a popular request, closes [#348](https://github.com/flow-mn/flow/issues/348)

### Fixes

* In transaction/account/category, and other pages with forms, clicking back button multiple times
  after changing data no longer shows multiple modal sheets. This mostly affected android.
* Platforms other than iOS no longer shows "App icon follows theme" option as it's not available, closes [#345](https://github.com/flow-mn/flow/issues/345)
* App no longer hangs when re-opening in some cases, closes [#370](https://github.com/flow-mn/flow/issues/370)
  * Thanks @tossj for submitting a fix

### Changes and improvements

* Now Flow shows warnings for ungranted notification/location permissions
* Flow now saves logs on-device. Logs contain information about certain actions being
  executed, and information about failures and errors in the app, and could be used
  for debugging.

  You can find logs at the end of the Preferences page

  > At the moment, most sensitive information stored on the app is transaction UUID,
  > which doesn't reveal any sensitive information without the data.

## Beta 0.12.0

### New features

* Now you can create and delete (except the default one) filter presets
* **[Experimental]** Now you can receive notifications for pending transactions on iOS and Android.
  It may support macOS in the future.
* Deleted transaction now go to "Trash bin". You can recover recently deleted
  items, closes [#294](https://github.com/flow-mn/flow/issues/294)
* Added [catppuccin](https://github.com/catppuccin/catppuccin) themes

### Changes and improvements

* Missing exchange rates warning no longer shows if you use only one currency
  across Flow
* Now you can group by "All time" - have your transactions in one big group...?
* Currency filter now longer shows when you only use single currency
* Slidable actions no longer preserve open panes when another opens in the same group
* Backup history entry now shows file size with extra decimal precision (e.g., 1mb -> 1.2mb)
* Modal pages will now respond to back buttons/gestures
* Confirming transfers no longer leaves the other transaction stranded

### Fixes

* Fixed total balance not updating in the account tab
* Deleting accounts and categories no longer leave you stranded in a "not found"
  page in some cases
* Fixed toggling `Transfers > Exclude from totals` would cause home tab flow to
  show incorrect data
* Updating account balance no longer creates multiple amendment transactions when
  updating/correcting the amount for the second and subsequent times
* Updating account balance no longer creates unnecessary `zero` amount transactions

## Beta 0.11.1

### Fixes

* [IMPORTANT] Fixed Stats tab first day of month (or any range) was missing
This led to incorrect avg. daily expense/income, which, now, is fixed.

### New fetures

* Now you can use OLED themes, closes [#288](https://github.com/flow-mn/flow/issues/288)
* Now you can sync your balance at an exact date, closes [#293](https://github.com/flow-mn/flow/issues/293)

## Beta 0.11.0

* Reworked stats tab (ongoing)
* Enhanced search options (ongoing)
  * Added partial and exact match mode
  * Added option to include description, closes [#269](https://github.com/flow-mn/flow/issues/269)
    At the time, it will only do substring (partial) matching.
* Now you can group transcations by hour, day, week, month, and year, closes [#256](https://github.com/flow-mn/flow/issues/256)
* Fixed that the default filters weren't updating when the day changes (at 00:00)

## Beta 0.10.2

### Improvements

* Date, time translations now support Turkish, fixes [#266](https://github.com/flow-mn/flow/issues/266)

## Beta 0.10.1

### New features

* Added Turkish language [#259](https://github.com/flow-mn/flow/issues/259) by @winstreakers

### Changes and improvements

* Now checking `Prefer full amounts` in Money formatting settings makes daily summaries
  show full amounts. Closes [#255](https://github.com/flow-mn/flow/issues/255)
* Now importing data triggers frecency data to update.

### Fixes

* Account tab "Total balance" no longer shows stale data

## Beta 0.10.0

### New features

* Now you can deactivate accounts.
  * Deactivated accounts will no longer show up in account selection
  sheets, and the accounts tab. It will still show up for older transactions, and reports.
  * You can find inactive accounts in Profile tab > Accounts

### Changes and improvements

* [BREAKING] Profile pictures are now stored elsewhere. Auto-migration will be in place for few builds.
Please reapply your profile picture if you need to.
* Now you are unable to permanently delete an account until you deactivate it.
* Now account in transaction page shows post-transcation balance instead of current balance
* Account selection sheet now shows current balance for each account
* Now you can import an old backup at the setup

### Fixes

* Fixed home page wasn't scrolling to the top when clicking on iOS app bar
* Now you can do ZIP backups that include account/profile photos, fixes [#173](https://github.com/flow-mn/flow/issues/173)
  and [#204](https://github.com/flow-mn/flow/issues/204)
* Transfers no longer incorrectly ask confirmation when nothing has changed on transaction page
* With updating flutter, fix of [#82](https://github.com/flow-mn/flow/issues/82) came

## Beta 0.9.0

### New features

* Home screen day title flow now converts all currencies into primary
* Markdown editor (transaction description) now has a preview, and minimal toolbar
* Now you can duplicate a transaction be swiping to the right, closes [#232](https://github.com/flow-mn/flow/issues/232)

### Changes

* Renamed upcoming/planned -> Pending transactions
* Home screen pending transactions time range settings has been revised.
  You will need to update your preferences again.
* Deprecated old theme system (light/dark). If you missed an update since
  this features was introduced, you will need to set up your themes agian.
* Now confirming pending transactions update date of transaction to the
  date of confirmation. You can disable this in **Preferences** >
  **Pending transactions**
* Haptic feedbacks setting has been moved, and now controls all haptics.
  (Including error feedbacks)

### Fixes and enhancements

* Transaction list tile title color is now fixed in light themes
* Wavy divider color now follows the theme change
* Disabled Autocorrect on transaction title, so it no longer alters suggestions
* Category and account detail page now doesn't include pending transactions in
  count and flow.
* Home tab search should work better now

## Beta 0.8.1

### New features

* Privacy mode - mask digits with asterisk (*)
* Choose between symbols or currency codes (e.g., `€` or `EUR`)
* Enable `Prefer full amounts` to see non-abbreviated amounts in flow/balances

### Changes

* Json exports now use **UTC** timezone
* Future transactions now require user confirmation by default. Closes [#120](https://github.com/flow-mn/flow/issues/120)
* Now it's possible to paste transaction amount in the numpad. Closes [#157](https://github.com/flow-mn/flow/issues/157)
* Map preview is no longer interactable in transaction detail page
* Map preview has been moved below the transaction date

### Small improvemets, fixes

* Fixed iOS launcher icons having 1 pixel gap (Figma export issue *sigh*)
* Now income/expense text on home screen no longer wraps to the next line
* Texts that automatically shrink to fit now synchronizes its size with siblings. If that makes sense...
* Stopped re-setting app icon when it's already the current icon
* Home tab income/expense no longer includes transfers **if exclude transfers from flow** is enabled

## Beta 0.8.0

* Fixed account card "this month" summary
* Added new theme selector
* Enhanced searching
* Added icons for each color (iOS exclusive)
* Added total balance in the accounts tab
* Added income/expense report in the home tab
* Swapped icon for income/expense buttons (oof)

## Beta 0.7.2

* Added themes, closes [#105](https://github.com/flow-mn/flow/issues/105)
* Add transaction description, type, and lat/long for CSV exports, closes [#203](https://github.com/flow-mn/flow/issues/203)

## Beta 0.7.1

* Fixed transfer transactions

## Beta 0.7.0

* Added an option to choose location on a map
* Fixed iOS locale

## Beta 0.6.2

* Fixed upcoming transactions config wasn't getting loaded initially, closes
  #187
* Added this week, this month, this year, and all time options for upcoming
  transactions, close #186
* Fixed today's transactions made in future were included in non-future
  transactions
* Now it's possible to add location data to your transactions, disabled by default
* Added automatic location data attachment, disabled by default
* Added a map preview ([osm](https://www.openstreetmap.org/))
* Now it's possible to set transaction extensions' transaction uuid after
  it's initialized
* TODO (@sadespresso) will do an option to choose a location from map even
  if you choose to not give location permissions

## Beta 0.6.1

* Added the gap back in pie chart
* Added `en_IN` locale
* Added optional description field for transactions
* Added little bit breathing space for dialog buttons 🥳

## Beta 0.6.0

* Added exchange rates, currently only works in Stats tab
* Stats tab:
  * Converts all money to the primary currency
  * Now separates income/expense
  * Fallback when there's no exchange rate
* Home tab
  * Search, filter transactions
  * Set planned transaction preferences @ preferences page
* Minor, QoL
  * Added error builder for Image `FlowIcon`s when the image is missing
  * TimeRange selector now listens for mouse wheel scroll
  * Frecency data updates one per day max. (was updating at every launch before)
  * Updated theme to correct `activeColor` for radio/checkboxes and its lists
* Flutter upgraded to 3.24.0
* Dart upgraded to 3.5

## Beta 0.5.5

* Selecting icons should be slightly better
* Now icons (Material Symbols and Simple Icons) are searchable (only in English)
* Improved backup history empty UI
* Fixed number format was messed up when dividing with input sheet calculator
* When making changes, pages will now confirm to close without saving.
(converted form pages -> modals)

## Beta 0.5.3

* Fixed entering decimal amount with leading '0' decimal was impossible.
(e.g., `1.02` was impossible to input)
* Calculator percent button now adds/subtracts percent of initial value when adding/subtracting
* [iOS only] Now uses iOS system language settings for app language

## Beta 0.5.2

* Fixed transaction page date selector's time was always set to **zero** (12AM)
* Now uses [pie_menu](https://pub.dev/packages/pie_menu) from pub.dev since
fork's additional features have are in the new release
* Uses serializer from [`moment_dart`](https://github.com/sadespresso/moment_dart)
* Saves all backups in app data, fixes [#131](https://github.com/flow-mn/flow/issues/131)
* Backups are now deletable
* Minor improvements

## Beta 0.5.1

* [FEAT] Customize order of new transaction buttons by @sadespresso in <https://github.com/flow-mn/flow/pull/148>
* Reform account edit page by @sadespresso in <https://github.com/flow-mn/flow/pull/149>
* [FEAT] Customize order of new transaction buttons by @sadespresso in <https://github.com/flow-mn/flow/pull/148>
* Reform account edit page by @sadespresso in <https://github.com/flow-mn/flow/pull/149>

## Beta 0.5.0

* Added calculator by @sadespresso in <https://github.com/flow-mn/flow/pull/147>
* Uses correct control modifier - `Meta` for macOS and iOS, `Control` for others
* Comma separator is now displayed correctly when inputting amount
* Minor UX tweaks

## Beta 0.4.3

* Fix Category page re renders upon change in db by @sadespresso in <https://github.com/flow-mn/flow/pull/140>
* Fix `CustomRange.end` goes 'til the end of the day by @sadespresso in <https://github.com/flow-mn/flow/pull/141>
* Fix Time range selector bottom sheet overflows by @sadespresso in <https://github.com/flow-mn/flow/pull/142>
* Fix Category page re renders upon change in db by @sadespresso in <https://github.com/flow-mn/flow/pull/140>
* Fix `CustomRange.end` goes 'til the end of the day by @sadespresso in <https://github.com/flow-mn/flow/pull/141>
* Fix Time range selector bottom sheet overflows by @sadespresso in <https://github.com/flow-mn/flow/pull/142>

## Beta 0.4.2

* Category page reform by @sadespresso in <https://github.com/flow-mn/flow/pull/135>
* feat: memoize account names by @sadespresso in <https://github.com/flow-mn/flow/pull/129>
* Upcoming transaction hitbox by @sadespresso in <https://github.com/flow-mn/flow/pull/132>
* Title suggestion improvement by @sadespresso in <https://github.com/flow-mn/flow/pull/134>
* Category page reform by @sadespresso in <https://github.com/flow-mn/flow/pull/135>
* feat: memoize account names by @sadespresso in <https://github.com/flow-mn/flow/pull/129>
* Upcoming transaction hitbox by @sadespresso in <https://github.com/flow-mn/flow/pull/132>
* Title suggestion improvement by @sadespresso in <https://github.com/flow-mn/flow/pull/134>
* Minor UI and l10n improvements

## Beta 0.4.1

* fix minus sign missing by @sadespresso in <https://github.com/flow-mn/flow/pull/125>
* Fallback to English when translation keys are missing by @sadespresso in <https://github.com/flow-mn/flow/pull/126>
* l10n: add missing italian transactions by @sadespresso in <https://github.com/flow-mn/flow/pull/123>

## Beta 0.4.0

* Upcoming transactions by @sadespresso in <https://github.com/flow-mn/flow/pull/122>
* add it-IT language by @albertorizzi in <https://github.com/flow-mn/flow/pull/116>
* Translation missing by @sadespresso in <https://github.com/flow-mn/flow/pull/111>
* Fixed new transaction date wasn't being set
* Fixed transfer titles not being set

## Beta 0.3.4

* Added year/month selector, closes [#85](https://github.com/flow-mn/flow/issues/85)
* No longer uses `AutomiaticKeepAlive` for stats tab, but will change this later. Fixes [#94](https://github.com/flow-mn/flow/issues/94)
* Limited stats tab's pie chart to 300px

## Beta 0.3.3

* Fix transaction date doesn't get updated, closes [#100](https://github.com/flow-mn/flow/issues/100)
* Improve setup by [#103](https://github.com/flow-mn/flow/pull/103)

## Beta 0.3.2

* Fixed transaction page title suggestion was behaving differently from prior
  releases. Improved UX

## Beta 0.3.1

* Transaction page now suggests title based on relevancy (category, account, etc)
* Removed minus (`-`) sign in expense transaction input sheet, closes [#88](https://github.com/flow-mn/flow/issues/88)
* Setup page bottom buttons are now rendered in `SafeArea` ()
* Fixed stats tab custom range selection not updating the state (21940fd775c9c0d05e8c70da7d682b24bfa0199c)
* Added Mongolian localization for the iOS project, closes [#72](https://github.com/flow-mn/flow/issues/72)

## Beta 0.3.0

* Initial beta release
