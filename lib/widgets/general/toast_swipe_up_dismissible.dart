import "package:flutter/material.dart";
import "package:toastification/toastification.dart";

/// Adds swipe up to dismiss, since [DismissDirection] can't express
/// horizontal + up, and toastification only takes one direction.
class ToastSwipeUpDismissible extends StatefulWidget {
  final ToastificationItem item;
  final Widget child;

  const ToastSwipeUpDismissible({
    super.key,
    required this.item,
    required this.child,
  });

  @override
  State<ToastSwipeUpDismissible> createState() =>
      _ToastSwipeUpDismissibleState();
}

class _ToastSwipeUpDismissibleState extends State<ToastSwipeUpDismissible> {
  double _progress = 0.0;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey("dismiss-up-${widget.item.id}"),
      direction: .up,
      behavior: .deferToChild,
      // Auto closing during the resize would leave a dismissed [Dismissible] in
      // the tree, which throws
      resizeDuration: null,
      onUpdate: (details) => setState(() => _progress = details.progress),
      onDismissed: (_) =>
          toastification.dismiss(widget.item, showRemoveAnimation: false),
      child: Opacity(opacity: 1.0 - _progress, child: widget.child),
    );
  }
}
