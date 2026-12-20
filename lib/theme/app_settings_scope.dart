import 'package:flutter/widgets.dart';

class AppSettingsScope extends InheritedWidget {
  final int fontSize;
  final bool monospace;

  const AppSettingsScope({
    super.key,
    required this.fontSize,
    required this.monospace,
    required super.child,
  });

  static AppSettingsScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppSettingsScope>();
  }

  @override
  bool updateShouldNotify(AppSettingsScope oldWidget) {
    return fontSize != oldWidget.fontSize || monospace != oldWidget.monospace;
  }
}
