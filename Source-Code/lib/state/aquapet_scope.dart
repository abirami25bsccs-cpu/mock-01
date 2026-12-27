import 'package:flutter/widgets.dart';

import 'aquapet_controller.dart';

/// Provides the [AquapetController] to the widget tree.
class AquapetScope extends InheritedNotifier<AquapetController> {
  const AquapetScope({
    super.key,
    required AquapetController controller,
    required super.child,
  }) : super(notifier: controller);

  static AquapetController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AquapetScope>();
    assert(scope != null, 'No AquapetScope found in context.');
    return scope!.notifier!;
  }
}
