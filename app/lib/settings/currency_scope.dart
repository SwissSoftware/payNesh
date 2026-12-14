import 'package:flutter/widgets.dart';

import 'settings_controller.dart';

class CurrencyScope extends InheritedNotifier<SettingsController> {
  const CurrencyScope({
    super.key,
    required SettingsController controller,
    required Widget child,
  }) : super(notifier: controller, child: child);

  String get currency => notifier?.settings?.currency ?? 'CHF';

  static String of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CurrencyScope>()?.currency ??
      'CHF';

  static SettingsController? controllerOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<CurrencyScope>()?.notifier;

  static Widget wrap(BuildContext context, Widget child) {
    final controller = controllerOf(context);
    return controller == null
        ? child
        : CurrencyScope(controller: controller, child: child);
  }

  @override
  bool updateShouldNotify(CurrencyScope oldWidget) =>
      currency != oldWidget.currency;
}
