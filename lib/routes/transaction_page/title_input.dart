import "package:flow/entity/category.dart";
import "package:flow/entity/transaction.dart";
import "package:flow/l10n/extensions.dart";
import "package:flow/objectbox.dart";
import "package:flow/objectbox/actions.dart";
import "package:flow/providers/categories_provider.dart";
import "package:flow/theme/theme.dart";
import "package:flow/widgets/general/flow_icon.dart";
import "package:flow/widgets/general/frame.dart";
import "package:flutter/material.dart";

class TitleInput extends StatelessWidget {
  final FocusNode focusNode;
  final TextEditingController controller;

  final int? selectedAccountId;
  final int? selectedCategoryId;
  final TransactionType transactionType;

  final double? amount;
  final String? currency;
  final DateTime? transactionDate;

  final String fallbackTitle;

  final bool suggestTitles;

  /// Called with the category last used with the picked title. Leave as `null`
  /// when picking a title shouldn't change the category.
  final ValueChanged<Category?>? onCategorySuggested;

  final Function(String) onSubmitted;

  const TitleInput({
    super.key,
    required this.focusNode,
    required this.controller,
    this.selectedAccountId,
    this.selectedCategoryId,
    this.amount,
    this.currency,
    this.transactionDate,
    required this.transactionType,
    required this.fallbackTitle,
    this.suggestTitles = true,
    this.onCategorySuggested,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final CategoriesProvider categories = CategoriesProvider.of(context);

    return Frame(
      child: Autocomplete<RelevanceScoredTitle>(
        focusNode: focusNode,
        textEditingController: controller,
        optionsBuilder: (value) =>
            suggestTitles ? getAutocompleteOptions(value.text) : const [],
        displayStringForOption: (option) => option.title,
        onSelected: (option) {
          controller.text = option.title;
          onCategorySuggested?.call(categories.get(option.categoryId));
        },
        optionsViewBuilder: (context, onSelected, options) => Container(
          decoration: BoxDecoration(
            color: context.colorScheme.surface,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(8.0),
              bottomRight: Radius.circular(8.0),
            ),
            border: BoxBorder.all(color: context.flowColors.semi),
            boxShadow: [
              BoxShadow(
                color: const Color(0x05000000),
                blurRadius: 16.0,
                offset: const Offset(0, 0),
              ),
              BoxShadow(
                color: const Color(0x10000000),
                blurRadius: 4.0,
                offset: const Offset(0, 0),
              ),
            ],
          ),
          padding: EdgeInsets.all(8.0),
          child: Material(
            type: .transparency,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: options
                  .map(
                    (item) => ListTile(
                      leading: onCategorySuggested == null
                          ? null
                          : _buildCategoryIcon(categories.get(item.categoryId)),
                      title: Text(item.title),
                      onTap: () => onSelected(item),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
        fieldViewBuilder:
            (context, textEditingController, focusNode, onFieldSubmitted) =>
                TextField(
                  controller: controller,
                  focusNode: focusNode,
                  style: context.textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                  maxLength: Transaction.maxTitleLength,
                  onSubmitted: onSubmitted,
                  autocorrect: false,
                  decoration: InputDecoration(
                    hintText: fallbackTitle,
                    hintStyle: context.textTheme.headlineMedium?.copyWith(
                      color: context.textTheme.headlineMedium?.color?.withAlpha(
                        0x80,
                      ),
                    ),
                    border: UnderlineInputBorder(),
                    counter: const SizedBox.shrink(),
                  ),
                ),
      ),
    );
  }

  Widget _buildCategoryIcon(Category? category) => category == null
      ? const SizedBox(width: 24.0)
      : Semantics(
          label: category.name,
          child: FlowIcon(category.icon, colorScheme: category.colorScheme),
        );

  Future<List<RelevanceScoredTitle>> getAutocompleteOptions(String query) =>
      ObjectBox()
          .transactionTitleSuggestions(
            currentInput: query,
            accountId: selectedAccountId,
            categoryId: selectedCategoryId,
            type: transactionType,
            amount: amount,
            currency: currency,
            transactionDate: transactionDate,
            limit: 5,
          )
          .then(
            (results) => results
                .where((item) => item.title != "transaction.fallbackTitle".tr())
                .toList(),
          );
}
