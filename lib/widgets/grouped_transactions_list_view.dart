import "dart:async";

import "package:flow/data/transaction_filter.dart";
import "package:flow/entity/transaction.dart";
import "package:flow/l10n/extensions.dart";
import "package:flow/objectbox/actions.dart";
import "package:flow/prefs/local_preferences.dart";
import "package:flow/services/transactions.dart";
import "package:flow/services/user_preferences.dart";
import "package:flow/utils/utils.dart";
import "package:flow/widgets/transaction_list_tile.dart";
import "package:flow/widgets/transactions_selection_controller.dart";
import "package:flutter/gestures.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_slidable/flutter_slidable.dart";
import "package:moment_dart/moment_dart.dart";

enum GroupedTransactionsListViewType {
  list(false),
  sliver(true),
  reorderable(false),
  sliverReorderable(true);

  final bool isSliver;

  bool get isReorderable => this == reorderable || this == sliverReorderable;

  const GroupedTransactionsListViewType(this.isSliver);
}

class GroupedTransactionsListView extends StatefulWidget {
  /// When null, same as [itemPadding]
  final EdgeInsets? groupHeaderPadding;

  /// Top padding for the first header
  final EdgeInsets? mainHeaderPadding;

  /// Rendered in order.
  final Map<TimeRange, List<Transaction>> transactions;

  /// Rendered in order.
  final Map<TimeRange, List<Transaction>>? pendingTransactions;

  final Widget Function(
    bool pendingGroup,
    TimeRange range,
    List<Transaction> transactions,
  )
  headerBuilder;

  /// Divider to displayed between future/past transactions. How it's divided
  /// is based on [anchor]
  final Widget? pendingDivider;

  /// A widget rendered after all pending transactions
  final Widget? pendingTrailing;

  /// Used to determine which transactions are considered future or past.
  ///
  /// For now, only [pendingDivider] makes use of this
  final DateTime? anchor;

  /// When set to true, displays one side of transfer transactions as empty [Container]s
  final bool shouldCombineTransferIfNeeded;

  final ScrollController? controller;

  final Widget? mainHeader;

  final TransactionGroupRange? groupBy;

  /// Set this to [true] to make it always unobscured
  ///
  /// Set this to [false] to make it always obscured
  ///
  /// Set this to [null] to use the default behavior
  final bool? overrideObscure;

  final GroupedTransactionsListViewType listType;

  /// When provided, tiles render with selection affordances and tapping the
  /// leading icon (or any tap when selection is active) toggles selection.
  /// So does a long press, which in a reorderable list has to be let go without
  /// dragging. Reordering is suppressed while selection is active.
  final TransactionsSelectionController? selectionController;

  const GroupedTransactionsListView({
    super.key,
    required this.transactions,
    required this.headerBuilder,
    this.pendingTransactions,
    this.controller,
    this.mainHeader,
    this.pendingDivider,
    this.pendingTrailing,
    this.anchor,
    this.groupHeaderPadding,
    this.groupBy,
    this.overrideObscure,
    this.mainHeaderPadding,
    this.shouldCombineTransferIfNeeded = false,
    this.listType = GroupedTransactionsListViewType.list,
    this.selectionController,
  });

  @override
  State<GroupedTransactionsListView> createState() =>
      _GroupedTransactionsListViewState();
}

class _GroupedTransactionsListViewState
    extends State<GroupedTransactionsListView> {
  late bool globalPrivacyMode;

  Offset _touchedAt = Offset.zero;

  Transaction? _held;
  Offset _heldFrom = Offset.zero;
  bool _heldMoved = false;

  Widget? get header => widget.mainHeader;

  @override
  void initState() {
    super.initState();

    globalPrivacyMode = TransitiveLocalPreferences().sessionPrivacyMode.get();
    TransitiveLocalPreferences().sessionPrivacyMode.addListener(
      _privacyModeUpdate,
    );
    UserPreferencesService().valueNotifier.addListener(_rerender);
    widget.selectionController?.addListener(_rerender);
  }

  @override
  void didUpdateWidget(covariant GroupedTransactionsListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectionController != widget.selectionController) {
      oldWidget.selectionController?.removeListener(_rerender);
      widget.selectionController?.addListener(_rerender);
    }
  }

  @override
  void dispose() {
    TransitiveLocalPreferences().sessionPrivacyMode.removeListener(
      _privacyModeUpdate,
    );

    UserPreferencesService().valueNotifier.removeListener(_rerender);
    widget.selectionController?.removeListener(_rerender);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool combineTransfers =
        widget.shouldCombineTransferIfNeeded &&
        UserPreferencesService().combineTransfers;

    // Headers are paired with stable keys so their state survives rebuilds
    final List<Object> flattened = [
      if (header != null) (const ValueKey("main-header"), header!),
      if (widget.pendingTransactions != null)
        for (final entry in widget.pendingTransactions!.entries) ...[
          (
            ValueKey(("header", true, entry.key)),
            widget.headerBuilder(true, entry.key, entry.value),
          ),
          ...entry.value,
        ],
      if (widget.pendingTrailing != null)
        (const ValueKey("pending-trailing"), widget.pendingTrailing!),
      if (widget.pendingDivider != null &&
          widget.pendingTransactions?.isNotEmpty == true &&
          widget.transactions.isNotEmpty)
        (const ValueKey("pending-divider"), widget.pendingDivider!),
      for (final entry in widget.transactions.entries) ...[
        (
          ValueKey(("header", false, entry.key)),
          widget.headerBuilder(false, entry.key, entry.value),
        ),
        ...entry.value,
      ],
      Padding(padding: EdgeInsets.only(bottom: 16.0), child: SizedBox.shrink()),
    ];

    final EdgeInsets headerPadding =
        widget.groupHeaderPadding ??
        const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0);

    Widget itemBuilder(
      BuildContext context,
      int index,
    ) => switch (flattened[index]) {
      (Padding widgetWithPadding) => Container(
        key: const ValueKey("footer"),
        child: widgetWithPadding,
      ),
      (Key key, Widget header) => Padding(
        key: key,
        padding: index == 0
            ? (widget.mainHeaderPadding ?? headerPadding)
            : headerPadding,
        child: header,
      ),
      (Transaction transaction) => ReorderableDelayedDragStartListener(
        index: index,
        key: ValueKey(transaction.uuid),
        enabled: widget.selectionController?.active != true,
        child: Listener(
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          child: TransactionListTile(
            key: ValueKey(transaction.id),
            combineTransfers: combineTransfers,
            transaction: transaction,
            dismissibleKey: ValueKey(transaction.id),
            moveToTrashFn: () => _moveToTrash(transaction),
            recoverFromTrashFn: () => transaction.recoverFromTrashBin(),
            confirmFn: ([bool confirm = true]) {
              final bool updateTransactionDate = LocalPreferences()
                  .pendingTransactions
                  .updateDateUponConfirmation
                  .get();

              if (confirm) {
                unawaited(
                  transaction.confirmPrompted(context, updateTransactionDate),
                );
              } else {
                transaction.confirm(false, updateTransactionDate);
              }
            },
            duplicateFn: () => transaction.duplicate(),
            overrideObscure: widget.overrideObscure,
            groupRange: widget.groupBy,
            selectionActive: widget.selectionController?.active ?? false,
            selected:
                widget.selectionController?.contains(transaction.uuid) ?? false,
            onSelectionToggle: widget.selectionController == null
                ? null
                : () => widget.selectionController!.toggle(transaction),
            onLongPress:
                widget.selectionController == null ||
                    widget.listType.isReorderable
                ? null
                : () => widget.selectionController!.toggle(transaction),
          ),
        ),
      ),
      (_) => Container(),
    };

    final Widget list = switch (widget.listType) {
      GroupedTransactionsListViewType.list => ListView.builder(
        controller: widget.controller,
        itemBuilder: itemBuilder,
        itemCount: flattened.length,
      ),
      GroupedTransactionsListViewType.sliver => SliverList.builder(
        itemBuilder: itemBuilder,
        itemCount: flattened.length,
      ),
      GroupedTransactionsListViewType.reorderable =>
        ReorderableListView.builder(
          itemBuilder: itemBuilder,
          buildDefaultDragHandles: false,
          itemCount: flattened.length,
          onReorder: (i, j) => _onReorder(i, j, flattened),
          onReorderStart: (i) => _onHold(flattened[i]),
          onReorderEnd: (_) => _onRelease(),
          proxyDecorator: _liftRow,
        ),
      GroupedTransactionsListViewType.sliverReorderable =>
        SliverReorderableList(
          itemBuilder: itemBuilder,
          itemCount: flattened.length,
          onReorder: (i, j) => _onReorder(i, j, flattened),
          onReorderStart: (i) => _onHold(flattened[i]),
          onReorderEnd: (_) => _onRelease(),
          proxyDecorator: _liftRow,
        ),
    };

    return SlidableAutoCloseBehavior(child: list);
  }

  void _privacyModeUpdate() {
    globalPrivacyMode = TransitiveLocalPreferences().sessionPrivacyMode.get();
    if (!mounted) return;
    setState(() {});
  }

  void _onPointerDown(PointerDownEvent event) {
    _touchedAt = event.position;
  }

  void _onPointerMove(PointerMoveEvent event) {
    if ((event.position - _heldFrom).distance > kTouchSlop) _heldMoved = true;
  }

  void _onHold(Object item) {
    if (item is! Transaction) return;

    _held = item;
    _heldFrom = _touchedAt;
    _heldMoved = false;

    if (LocalPreferences().enableHapticFeedback.get()) {
      HapticFeedback.mediumImpact();
    }
  }

  /// Dragging a held row moves it to another date, letting go of it without
  /// dragging selects it.
  void _onRelease() {
    final Transaction? held = _held;
    _held = null;

    if (held == null || _heldMoved) return;

    widget.selectionController?.toggle(held);
  }

  Widget _liftRow(Widget child, int index, Animation<double> animation) =>
      AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Material(
          elevation: 6.0 * Curves.easeInOut.transform(animation.value),
          child: child,
        ),
        child: child,
      );

  void _onReorder(int oldIndex, int newIndex, List flattened) {
    if (widget.selectionController?.active == true) return;

    // Past either end there's no neighbour to take a date from
    newIndex = newIndex.clamp(
      flattened.indexWhere((item) => item is Transaction),
      flattened.length - 1,
    );
    if (oldIndex == newIndex) return;

    final a = flattened[oldIndex];
    dynamic b = flattened[newIndex];

    final int direction = oldIndex - newIndex;

    final List priorities = [];

    if (direction > 0) {
      priorities.add(flattened[newIndex]);
      if (newIndex < flattened.length - 2) {
        priorities.add(flattened[newIndex - 1]);
      }
    } else {
      if (newIndex >= 1) {
        priorities.add(flattened[newIndex - 1]);
      }

      priorities.add(flattened[newIndex]);
    }

    priorities.add(b);

    for (var p in priorities) {
      if (p is Transaction) {
        _updateDate(a, p.transactionDate);
        return;
      }
    }
  }

  void _updateDate(Transaction transaction, DateTime date) {
    final DateTime previousDate = transaction.transactionDate;
    if (previousDate == date) return;

    TransactionsService().updateTransactionDateSync(transaction, date);

    context.showToast(
      text: "transaction.dateChanged".t(context, date.toMoment().calendar()),
      action: (
        label: "general.undo".t(context),
        onPressed: () {
          final Transaction? latest = TransactionsService().getOneSync(
            transaction.id,
          );
          if (latest == null) return;
          TransactionsService().updateTransactionDateSync(latest, previousDate);
        },
      ),
    );
  }

  Future<void> _moveToTrash(Transaction transaction) async {
    final bool moved = await transaction.moveToTrashBin(context);
    if (!moved || !mounted) return;

    context.showToast(
      text: "transaction.moveToTrashBin.success".t(context),
      // Recurring deletions may affect many transactions, so no undo there
      action: transaction.isRecurring
          ? null
          : (
              label: "general.undo".t(context),
              onPressed: () => transaction.recoverFromTrashBin(),
            ),
    );
  }

  void _rerender() {
    if (!mounted) return;
    setState(() {});
  }
}
