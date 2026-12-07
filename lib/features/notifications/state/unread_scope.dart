import 'package:flutter/widgets.dart';

import 'unread_controller.dart';

/// Hands the [UnreadController] down the tree.
class UnreadScope extends InheritedNotifier<UnreadController> {
  const UnreadScope({
    super.key,
    required UnreadController controller,
    required super.child,
  }) : super(notifier: controller);

  static UnreadController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UnreadScope>()?.notifier;
}
