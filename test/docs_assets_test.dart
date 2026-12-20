import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/helpers/language_names.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:godotclassreference/models/config_content.dart';
import 'package:isar_plus/isar_plus.dart';

import 'helpers/docs_test_helpers.dart';

void main() {
  final configFile = File('assets/config.json');
  final hasAssets = docsAssetsAvailable();
  final skipReason = hasAssets
      ? null
      : 'Docs assets not found. Run `dart run tools/fetch_isar.dart --output assets/` first.';

  group('bundled documentation assets', () {
    late ConfigContent config;

    setUpAll(() async {
      if (!hasAssets) return;
      expect(
        await ensureTestIsarInitialized(),
        isTrue,
        reason: 'Could not locate the native Isar library for this platform.',
      );
      config = ConfigContent.fromJson(
        jsonDecode(configFile.readAsStringSync()) as Map<String, dynamic>,
      );
    });

    test('config covers all supported versions and translation locales', () {
      expect(config.updateDate, isNotNull);
      expect(config.updateDate!.trim(), isNotEmpty);

      for (final version in godotVersions) {
        expect(
          config.branchTranslations.containsKey(version),
          isTrue,
          reason: 'config.json is missing branch entry for $version',
        );
        final locales = config.branchTranslations[version]!;
        if ((double.tryParse(version) ?? 0) >= 3.4) {
          expect(
            locales,
            isNotEmpty,
            reason: '$version should list at least one translation locale',
          );
          for (final locale in locales) {
            expect(locale.trim(), isNotEmpty);
            expect(
              kTranslationNames.containsKey(locale),
              isTrue,
              reason: 'No readable language name for locale "$locale"',
            );
          }
        } else {
          expect(
            locales,
            isEmpty,
            reason: '$version should not list translations',
          );
        }
      }
    }, skip: skipReason);

    test(
      'every version database has expected classes, icons, and translations',
      () async {
        for (final version in godotVersions) {
          final dbName = 'godot_${version.replaceAll('.', '_')}';
          final dbFile = File('assets/$dbName.isar');
          expect(
            dbFile.existsSync(),
            isTrue,
            reason: 'Missing bundled database ${dbFile.path}',
          );

          final isar = await Isar.open(
            schemas: [
              ClassContentSchema,
              GodotIconSchema,
              TranslationSchema,
            ],
            directory: 'assets',
            name: dbName,
            inspector: false,
            maxSizeMiB: 4096,
          );

          try {
            final classes = isar.classContents.where().findAll();
            expect(
              classes.length,
              greaterThan(300),
              reason: '$version has unexpectedly few classes',
            );

            final byName = <String, ClassContent>{};
            for (final cls in classes) {
              expect(
                cls.name,
                isNotNull,
                reason: '$version contains a class without a name',
              );
              expect(
                cls.name!.trim(),
                isNotEmpty,
                reason: '$version contains an empty class name',
              );
              byName[cls.name!] = cls;
            }

            final node = byName['Node'];
            expect(node, isNotNull, reason: '$version is missing Node');
            expect(
              node!.methods,
              isNotEmpty,
              reason: '$version Node has no methods',
            );
            expect(
              node.description?.trim() ?? '',
              isNotEmpty,
              reason: '$version Node description is empty',
            );
            expect(
              node.briefDescription?.trim() ?? '',
              isNotEmpty,
              reason: '$version Node brief description is empty',
            );
            expect(
              node.inheritChain ?? '',
              contains('Object'),
              reason: '$version Node inherit chain should include Object',
            );

            final numericVersion = double.parse(version);
            if (numericVersion < 4.0) {
              expect(
                byName.containsKey('Spatial'),
                isTrue,
                reason: '$version should contain Spatial',
              );
              expect(
                byName.containsKey('Node3D'),
                isFalse,
                reason: '$version should not contain Node3D',
              );
            } else {
              expect(
                byName.containsKey('Node3D'),
                isTrue,
                reason: '$version should contain Node3D',
              );
              expect(
                byName.containsKey('Spatial'),
                isFalse,
                reason: '$version should not contain Spatial',
              );
            }

            if (numericVersion >= 3.0) {
              expect(
                isar.godotIcons.count(),
                greaterThan(0),
                reason: '$version should contain icons',
              );
            }

            final translations = isar.translations.where().findAll();
            final expectedLocales = config.branchTranslations[version]!;
            if (numericVersion >= 3.4) {
              expect(
                translations,
                isNotEmpty,
                reason: '$version should contain translation entries',
              );

              final availableLocales = <String>{};
              for (final entry in translations) {
                for (final locale in entry.translations ?? []) {
                  if ((locale.locale ?? '').isNotEmpty &&
                      (locale.value ?? '').trim().isNotEmpty) {
                    availableLocales.add(locale.locale!);
                  }
                }
              }
              for (final locale in expectedLocales) {
                expect(
                  availableLocales.contains(locale),
                  isTrue,
                  reason: '$version has no translated strings for "$locale"',
                );
              }

              final methodsEntry = translations
                  .where((entry) => entry.msgid == UIInfoKeys.methods)
                  .toList();
              expect(
                methodsEntry,
                isNotEmpty,
                reason: '$version is missing the "${UIInfoKeys.methods}" entry',
              );
              for (final locale in expectedLocales) {
                final translated =
                    methodsEntry.first.getTranslation(locale).trim();
                expect(
                  translated,
                  isNotEmpty,
                  reason:
                      '$version "${UIInfoKeys.methods}" translation is empty for "$locale"',
                );
              }
            } else {
              expect(
                translations,
                isEmpty,
                reason: '$version should not contain translations',
              );
            }
          } finally {
            await isar.close();
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
      skip: skipReason,
    );

    test(
      'representative UI labels are translated',
      () async {
        Future<String> labelFor(
          String version,
          String locale,
          String msgid,
        ) async {
          final dbName = 'godot_${version.replaceAll('.', '_')}';
          final isar = await Isar.open(
            schemas: [
              ClassContentSchema,
              GodotIconSchema,
              TranslationSchema,
            ],
            directory: 'assets',
            name: dbName,
            inspector: false,
            maxSizeMiB: 4096,
          );
          try {
            final entry =
                isar.translations.where().msgidEqualTo(msgid).findFirst();
            expect(
              entry,
              isNotNull,
              reason: '$version is missing translation entry "$msgid"',
            );
            return entry!.getTranslation(locale);
          } finally {
            await isar.close();
          }
        }

        expect(await labelFor('3.4', 'de', UIInfoKeys.methods), 'Methoden');
        expect(await labelFor('3.4', 'fr', UIInfoKeys.methods), 'Méthodes');
        expect(await labelFor('3.4', 'zh_CN', UIInfoKeys.methods), '方法');

        expect(await labelFor('4.0', 'es', UIInfoKeys.methods), 'Métodos');
        expect(await labelFor('4.0', 'fr', UIInfoKeys.methods), 'Méthodes');

        final german = await labelFor('4.8', 'de', UIInfoKeys.methods);
        final french = await labelFor('4.8', 'fr', UIInfoKeys.methods);
        final chinese = await labelFor('4.8', 'zh_Hans', UIInfoKeys.methods);
        expect(german, 'Methoden');
        expect(french, 'Méthodes');
        expect(chinese, isNot(UIInfoKeys.methods));
        expect(chinese.trim(), isNotEmpty);
      },
      timeout: const Timeout(Duration(minutes: 2)),
      skip: skipReason,
    );
  });
}
