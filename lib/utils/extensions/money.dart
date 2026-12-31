import "dart:math";

import "package:flow/data/exchange_rates.dart";
import "package:flow/data/money.dart";
import "package:flow/prefs/local_preferences.dart";
import "package:flow/services/currency_registry.dart";
import "package:flow/utils/extensions/string.dart";

extension MoneyConversion on Money {
  /// Converts this amount into [targetCurrency], returning `null` when the
  /// conversion isn't possible — no [rates], or an unsupported currency code —
  /// instead of throwing.
  ///
  /// Same-currency amounts are returned as-is. Analytics call sites treat a
  /// `null` result as "missing data" so a single unconvertible transaction
  /// never aborts a whole aggregation.
  double? tryConvertAmount(String targetCurrency, ExchangeRates? rates) {
    if (currency == targetCurrency) return amount;
    if (rates == null) return null;

    try {
      return convert(targetCurrency, rates).amount;
    } catch (_) {
      return null;
    }
  }

  /// Rounds [amount] to the decimal precision commonly used by [currency]
  double roundedAmount() {
    final num precision = pow(
      10,
      CurrencyRegistryService().getPreferredDecimalPrecision(currency) ?? 2,
    );

    return (amount * precision).round() / precision;
  }
}

extension MoneyPrivacy on Money {
  /// For places that need a plain string, e.g., tooltips. Prefer `MoneyText` or
  /// `MoneyTextBuilder`, since they update when privacy mode is toggled.
  String formatPrivacyAware({bool compact = false}) {
    final String text = formatMoney(
      compact: compact,
      useCurrencySymbol: LocalPreferences().useCurrencySymbol.get(),
    );

    return TransitiveLocalPreferences().sessionPrivacyMode.get()
        ? text.digitsObscured
        : text;
  }
}
