import 'package:flutter/widgets.dart';

class AppSettingsScope extends InheritedWidget {
  final int fontSize;
  final bool monospace;
  final String version;
  final String translation;
  final String defaultCodeLanguage;

  const AppSettingsScope({
    super.key,
    required this.fontSize,
    required this.monospace,
    required this.version,
    required this.translation,
    required this.defaultCodeLanguage,
    required super.child,
  });

  static AppSettingsScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppSettingsScope>();
  }

  @override
  bool updateShouldNotify(AppSettingsScope oldWidget) {
    return fontSize != oldWidget.fontSize ||
        monospace != oldWidget.monospace ||
        version != oldWidget.version ||
        translation != oldWidget.translation ||
        defaultCodeLanguage != oldWidget.defaultCodeLanguage;
  }
}
