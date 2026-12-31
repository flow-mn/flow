import "package:flow/data/money.dart";
import "package:flow/l10n/extensions.dart";
import "package:flow/prefs/local_preferences.dart";
import "package:flow/services/user_preferences.dart";
import "package:flow/theme/helpers.dart";
import "package:flow/utils/optional.dart";
import "package:flow/widgets/general/directional_chevron.dart";
import "package:flow/widgets/general/money_text.dart";
import "package:flow/widgets/sheets/select_currency_icu_pattern.dart";
import "package:flutter/material.dart";

class MoneyFormattingPreferencesPage extends StatefulWidget {
  const MoneyFormattingPreferencesPage({super.key});

  @override
  State<MoneyFormattingPreferencesPage> createState() =>
      _MoneyFormattingPreferencesPageState();
}

class _MoneyFormattingPreferencesPageState
    extends State<MoneyFormattingPreferencesPage> {
  @override
  Widget build(BuildContext context) {
    final bool preferFullAmounts = LocalPreferences().preferFullAmounts.get();
    final bool useCurrencySymbol = LocalPreferences().useCurrencySymbol.get();
    final bool showApproximatePrimaryAmount = LocalPreferences()
        .showApproximatePrimaryAmount
        .get();
    final bool hideZeroDecimals = UserPreferencesService().hideZeroDecimals;

    return Scaffold(
      appBar: AppBar(title: Text("preferences.moneyFormatting".t(context))),
      body: SingleChildScrollView(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              const SizedBox(height: 16.0),
              Center(
                child: MoneyText(
                  Money(12345678.90, UserPreferencesService().primaryCurrency),
                  initiallyAbbreviated: !preferFullAmounts,
                  tapToToggleAbbreviation: false,
                  overrideObscure: false,
                  style: context.textTheme.displaySmall,
                ),
              ),
              const SizedBox(height: 16.0),
              CheckboxListTile(
                title: Text(
                  "preferences.moneyFormatting.preferFull".t(context),
                ),
                subtitle: Text(
                  "preferences.moneyFormatting.preferFull.description".t(
                    context,
                  ),
                ),
                value: preferFullAmounts,
                onChanged: updatePreferFullAmounts,
              ),
              CheckboxListTile(
                title: Text(
                  "preferences.moneyFormatting.useCurrencySymbol".t(context),
                ),
                subtitle: Text(
                  "preferences.moneyFormatting.useCurrencySymbol.description".t(
                    context,
                  ),
                ),
                value: useCurrencySymbol,
                onChanged: updateUseCurrencySymbol,
              ),
              CheckboxListTile(
                title: Text(
                  "preferences.moneyFormatting.showApproximatePrimaryAmount".t(
                    context,
                  ),
                ),
                subtitle: Text(
                  "preferences.moneyFormatting.showApproximatePrimaryAmount.description"
                      .t(context),
                ),
                value: showApproximatePrimaryAmount,
                onChanged: updateShowApproximatePrimaryAmount,
              ),
              CheckboxListTile(
                title: Text(
                  "preferences.moneyFormatting.hideZeroDecimals".t(context),
                ),
                subtitle: Text(
                  "preferences.moneyFormatting.hideZeroDecimals.description".t(
                    context,
                  ),
                ),
                value: hideZeroDecimals,
                onChanged: updateHideZeroDecimals,
              ),
              ListTile(
                title: Text(
                  "preferences.moneyFormatting.setICUPattern".t(context),
                ),
                onTap: updateCustomICUCurrencyFormatter,
                trailing: const LeChevron(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void updatePreferFullAmounts(bool? newPreferFullAmounts) async {
    if (newPreferFullAmounts == null) return;

    await LocalPreferences().preferFullAmounts.set(newPreferFullAmounts);

    if (mounted) setState(() {});
  }

  void updateUseCurrencySymbol(bool? newUseCurrencySymbol) async {
    if (newUseCurrencySymbol == null) return;

    await LocalPreferences().useCurrencySymbol.set(newUseCurrencySymbol);

    if (mounted) setState(() {});
  }

  void updateShowApproximatePrimaryAmount(
    bool? newShowApproximatePrimaryAmount,
  ) async {
    if (newShowApproximatePrimaryAmount == null) return;

    await LocalPreferences().showApproximatePrimaryAmount.set(
      newShowApproximatePrimaryAmount,
    );

    if (mounted) setState(() {});
  }

  void updateHideZeroDecimals(bool? newHideZeroDecimals) {
    if (newHideZeroDecimals == null) return;

    UserPreferencesService().hideZeroDecimals = newHideZeroDecimals;

    if (mounted) setState(() {});
  }

  void updateCustomICUCurrencyFormatter() async {
    final Optional<String?>? result = await showModalBottomSheet(
      context: context,
      builder: (context) => SelectCurrencyIcuPattern(),
      isScrollControlled: true,
    );

    if (result == null) return;

    UserPreferencesService().icuCurrencyFormattingPattern = result.value;

    setState(() {});
  }
}
