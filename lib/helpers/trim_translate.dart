import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/helpers/translation_delegate.dart';
import 'package:godotclassreference/isar/manager/settings_repository.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:isar_plus/isar_plus.dart';

extension ContextExt on BuildContext {
  String translate(String key) {
    if (key.isEmpty) return "";

    // 1. Get the localization instance
    final loc = GearenceLocalizations.of(this);
    if (loc == null) return key;

    // 2. Return the translation or the original English key as a fallback
    return loc.translate(key);
  }
}

Map<String, String> batchTranslate(List<String> keys) {
  final docIsar = GetIt.I<Isar>(instanceName: MetadataKeys.docsIsarKey);
  final currentLocale =
      GetIt.I<SettingsRepository>().getTranslation().stringValue ?? 'en';

  final results = docIsar.translations
      .where()
      .anyOf(keys, (q, String key) => q.msgidEqualTo(key))
      .findAll();

  return {
    for (final result in results)
      if (result.msgid != null)
        result.msgid!: result.getTranslation(currentLocale),
  };
}
