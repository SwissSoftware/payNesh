import 'package:flutter/widgets.dart';

/// Lets the open section ask before the home shell switches to another one,
/// e.g. the floor plan editor with unsaved changes (change add-floor-plan,
/// design D5). One guard at a time: the open section's.
class SectionGuard {
  Future<bool> Function()? _guard;

  /// [guard] answers whether the section may be left.
  void register(Future<bool> Function() guard) => _guard = guard;

  void unregister(Future<bool> Function() guard) {
    if (identical(_guard, guard)) _guard = null;
  }

  Future<bool> mayLeave() async => _guard == null || await _guard!();
}

/// Provides the [SectionGuard] of the home shell to its sections.
class SectionGuardScope extends InheritedWidget {
  const SectionGuardScope({super.key, required this.guard, required super.child});

  final SectionGuard guard;

  static SectionGuard? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SectionGuardScope>()?.guard;

  @override
  bool updateShouldNotify(SectionGuardScope oldWidget) => guard != oldWidget.guard;
}
