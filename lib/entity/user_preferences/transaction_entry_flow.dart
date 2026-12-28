import "dart:convert";

import "package:flow/l10n/named_enum.dart";
import "package:json_annotation/json_annotation.dart";

part "transaction_entry_flow.g.dart";

@JsonValue("value")
enum TransactionEntryAction with LocalizedEnum {
  selectAccount("selectAccount"),
  selectPrimaryAccount("selectPrimaryAccount"),
  selectCategoryOrTransferAccount("selectCategoryOrTransferAccount"),
  inputAmount("inputAmount"),
  inputTitle("inputTitle"),
  selectTags("selectTags"),
  attachFiles("attachFiles");

  final String value;
  const TransactionEntryAction(this.value);

  @override
  String get localizationEnumName => "TransactionEntryAction";

  @override
  String get localizationEnumValue => value;
}

@JsonSerializable()
class TransactionEntryFlow {
  final List<TransactionEntryAction> actions;
  final bool abandonUponActionCancelled;
  final bool skipSelectedFields;
  final bool suggestTitles;
  final bool fillCategoryFromTitle;

  const TransactionEntryFlow({
    required this.actions,
    this.abandonUponActionCancelled = true,
    this.skipSelectedFields = true,
    this.suggestTitles = true,
    this.fillCategoryFromTitle = true,
  });

  const TransactionEntryFlow.defaults()
    : actions = const [
        TransactionEntryAction.selectAccount,
        TransactionEntryAction.selectCategoryOrTransferAccount,
        TransactionEntryAction.inputAmount,
        TransactionEntryAction.inputTitle,
      ],
      skipSelectedFields = true,
      abandonUponActionCancelled = false,
      suggestTitles = true,
      fillCategoryFromTitle = true;

  factory TransactionEntryFlow.fromJson(Map<String, dynamic> json) =>
      _$TransactionEntryFlowFromJson(json);
  Map<String, dynamic> toJson() => _$TransactionEntryFlowToJson(this);

  /// Will return the defaults if deserialization fails
  static TransactionEntryFlow deserialize(String? jsonString) {
    try {
      if (jsonString == null) {
        throw StateError("jsonString is null");
      }

      return TransactionEntryFlow.fromJson(jsonDecode(jsonString));
    } catch (_) {
      return const TransactionEntryFlow.defaults();
    }
  }

  String serialize() => jsonEncode(toJson());
}
