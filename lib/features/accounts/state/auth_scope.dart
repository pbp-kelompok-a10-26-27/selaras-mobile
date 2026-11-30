import 'package:flutter/widgets.dart';

import 'auth_controller.dart';

/// Hands the [AuthController] down the tree and rebuilds dependents when the
/// session changes.
class AuthScope extends InheritedNotifier<AuthController> {
  const AuthScope({
    super.key,
    required AuthController controller,
    required super.child,
  }) : super(notifier: controller);

  static AuthController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AuthScope>()?.notifier;

  static AuthController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'No AuthScope above this widget');
    return controller!;
  }
}
