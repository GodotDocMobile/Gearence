import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:godotclassreference/bloc/blocs.dart';
import 'package:godotclassreference/components/description_text.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/isar/manager/class_repository.dart';
import 'package:godotclassreference/isar/manager/settings_repository.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:godotclassreference/isar/schema/user_setting.dart';
import 'package:godotclassreference/screens/class_detail.dart';
import 'package:godotclassreference/screens/class_detail/class_info.dart';
import 'package:godotclassreference/theme/themes.dart';
import 'package:isar_plus/isar_plus.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/docs_test_helpers.dart';

void main() {
  final hasAssets = docsAssetsAvailable() &&
      File('assets/godot_3_4.isar').existsSync() &&
      File('assets/godot_4_0.isar').existsSync();

  group('documentation rendering', () {
    late Directory tempDir;
    late Isar prefsIsar;
    late SettingsRepository settingsRepo;
    Isar? currentDocsIsar;

    Future<void> useDocs(String version, String locale) async {
      if (GetIt.I.isRegistered<Isar>(instanceName: MetadataKeys.docsIsarKey)) {
        await GetIt.I.unregister<Isar>(
          instanceName: MetadataKeys.docsIsarKey,
        );
      }
      if (currentDocsIsar != null) {
        await currentDocsIsar!.close();
        currentDocsIsar = null;
      }
      ClassRepository.clear();

      final dbName = 'godot_${version.replaceAll('.', '_')}';
      currentDocsIsar = await Isar.open(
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
      GetIt.I.registerSingleton<Isar>(
        currentDocsIsar!,
        instanceName: MetadataKeys.docsIsarKey,
      );
      settingsRepo.saveSettings(
        settingsRepo.getTranslation()..stringValue = locale,
      );
    }

    Future<String> translatedLabel(String msgid, String locale) async {
      final entry =
          currentDocsIsar!.translations.where().msgidEqualTo(msgid).findFirst();
      return entry?.getTranslation(locale) ?? msgid;
    }

    setUpAll(() async {
      if (!hasAssets) return;
      expect(
        await ensureTestIsarInitialized(),
        isTrue,
        reason: 'Could not locate the native Isar library for this platform.',
      );
      tempDir = await Directory.systemTemp.createTemp('gearence_docs_test_');
      prefsIsar = await Isar.open(
        schemas: [UserSettingSchema],
        directory: tempDir.path,
        name: 'prefs',
        inspector: false,
      );
      settingsRepo = SettingsRepository(prefsIsar);
      GetIt.I.registerSingleton<SettingsRepository>(settingsRepo);
    });

    tearDownAll(() async {
      if (!hasAssets) return;
      if (GetIt.I.isRegistered<Isar>(instanceName: MetadataKeys.docsIsarKey)) {
        await GetIt.I.unregister<Isar>(
          instanceName: MetadataKeys.docsIsarKey,
        );
      }
      await currentDocsIsar?.close();
      ClassRepository.clear();
      if (GetIt.I.isRegistered<SettingsRepository>()) {
        await GetIt.I.unregister<SettingsRepository>();
      }
      await prefsIsar.close();
      if (tempDir.existsSync()) await tempDir.delete(recursive: true);
    });

    testWidgets(
      'DescriptionText resolves enum-valued constant links to Enums',
      (tester) async {
        await useDocs('4.8', 'en');
        await tester.runAsync(() => ClassRepository.init(currentDocsIsar!));

        await tester.pumpWidget(
          MaterialApp(
            theme: lightTheme,
            home: Scaffold(
              body: DescriptionText(
                className: 'Node',
                content:
                    'See [constant AUTO_TRANSLATE_MODE_DISABLED] and [constant NOTIFICATION_ENTER_TREE].',
                descriptionUsedBy: DescriptionUsedBy.Normal,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('AUTO_TRANSLATE_MODE_DISABLED'));
        await tester.pump();
        expect(blocs.tapEventBloc.state.propertyType, PropertyType.Enum);
        expect(
          blocs.tapEventBloc.state.fieldName,
          'AUTO_TRANSLATE_MODE_DISABLED',
        );

        await tester.tap(find.text('NOTIFICATION_ENTER_TREE'));
        await tester.pump();
        expect(blocs.tapEventBloc.state.propertyType, PropertyType.Constant);
        expect(
          blocs.tapEventBloc.state.fieldName,
          'NOTIFICATION_ENTER_TREE',
        );
        blocs.tapEventBloc.reached();
      },
      skip: !hasAssets,
    );

    testWidgets(
      'DescriptionText resolves global-scope constant links to owning class',
      (tester) async {
        await useDocs('4.8', 'en');
        await tester.runAsync(() => ClassRepository.init(currentDocsIsar!));

        expect(ClassRepository.getClass('@GlobalScope'), isNotNull);

        await tester.pumpWidget(
          MaterialApp(
            theme: lightTheme,
            home: Scaffold(
              body: DescriptionText(
                className: '@GDScript',
                content: 'See also [constant PROPERTY_HINT_GLOBAL_FILE].',
                descriptionUsedBy: DescriptionUsedBy.Normal,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('PROPERTY_HINT_GLOBAL_FILE'));
        await tester.pump();
        expect(blocs.tapEventBloc.state.className, '@GlobalScope');
        expect(blocs.tapEventBloc.state.propertyType, PropertyType.Enum);
        expect(
          blocs.tapEventBloc.state.fieldName,
          'PROPERTY_HINT_GLOBAL_FILE',
        );
        blocs.tapEventBloc.reached();
      },
      skip: !hasAssets,
    );

    testWidgets(
      'DescriptionText renders BBCode links, code, and formatting',
      (tester) async {
        await useDocs('4.8', 'en');

        await tester.pumpWidget(
          MaterialApp(
            theme: lightTheme,
            home: Scaffold(
              body: DescriptionText(
                className: 'Node',
                content:
                    'Affects [GPUParticles3D] with [b]bold[/b], [code]foo()[/code], and [method add_child].',
                descriptionUsedBy: DescriptionUsedBy.Normal,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('[b]', findRichText: true), findsNothing);
        expect(
          find.textContaining('[GPUParticles3D]', findRichText: true),
          findsNothing,
        );
        expect(find.textContaining('bold', findRichText: true), findsOneWidget);
        expect(find.text('GPUParticles3D'), findsOneWidget);
        expect(find.text('foo()'), findsOneWidget);
        expect(find.text('add_child()'), findsOneWidget);
      },
      skip: !hasAssets,
    );

    testWidgets(
      'ClassInfo renders brief description BBCode with real class links',
      (tester) async {
        await useDocs('4.8', 'en');
        final cls = currentDocsIsar!.classContents
            .where()
            .nameEqualTo('GPUParticlesCollisionBox3D')
            .findFirst();
        expect(cls, isNotNull);

        await tester.pumpWidget(
          MaterialApp(
            theme: lightTheme,
            home: Scaffold(
              body: ClassInfo(clsContent: cls),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining('[GPUParticles3D]', findRichText: true),
          findsNothing,
        );
        expect(find.text('GPUParticles3D'), findsWidgets);
        expect(
          find.textContaining(
            'box-shaped 3D particle collision shape',
            findRichText: true,
          ),
          findsWidgets,
        );
      },
      skip: !hasAssets,
    );

    testWidgets(
      'ClassInfo renders translated brief descriptions across versions',
      (tester) async {
        final cases = [
          ('3.4', 'de'),
          ('4.0', 'fr'),
          ('4.8', 'zh_Hans'),
        ];

        for (final (version, locale) in cases) {
          await useDocs(version, locale);
          final allTranslations = {
            for (final entry in currentDocsIsar!.translations.where().findAll())
              if (entry.msgid != null) entry.msgid!: entry,
          };
          final classes = currentDocsIsar!.classContents.where().findAll();
          ClassContent? translatedClass;
          String? expectedBrief;
          for (final cls in classes) {
            final brief = cls.briefDescription;
            if (brief == null || brief.trim().isEmpty || brief.contains('[')) {
              continue;
            }
            final entry = allTranslations[brief];
            if (entry == null) continue;
            final value = entry.getTranslation(locale);
            if (value != brief && value.trim().isNotEmpty) {
              translatedClass = cls;
              expectedBrief = value;
              break;
            }
          }
          expect(
            translatedClass,
            isNotNull,
            reason:
                '$version/$locale has no translated plain brief descriptions',
          );
          final expectedLabel = allTranslations[UIInfoKeys.briefDescription]
                  ?.getTranslation(locale) ??
              UIInfoKeys.briefDescription;

          await tester.pumpWidget(
            MaterialApp(
              theme: lightTheme,
              home: Scaffold(
                body: ClassInfo(
                  key: ValueKey('$version-$locale'),
                  clsContent: translatedClass,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(expectedLabel),
            findsOneWidget,
            reason: '$version/$locale did not render translated section label',
          );
          expect(
            find.textContaining(expectedBrief!, findRichText: true),
            findsWidgets,
            reason:
                '$version/$locale did not render translated brief description',
          );

          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
      skip: !hasAssets,
    );

    testWidgets(
      'ClassDetail renders translated tabs and methods across versions',
      (tester) async {
        final cases = [
          ('3.4', 'de'),
          ('4.0', 'fr'),
          ('4.8', 'zh_Hans'),
        ];

        for (final (version, locale) in cases) {
          await useDocs(version, locale);
          await tester.runAsync(() => ClassRepository.init(currentDocsIsar!));

          final methodsLabel =
              await translatedLabel(UIInfoKeys.methods, locale);
          final infoLabel = await translatedLabel(UIInfoKeys.info, locale);

          await tester.pumpWidget(
            MaterialApp(
              theme: lightTheme,
              home: ClassDetail(
                key: ValueKey('detail-$version-$locale'),
                className: 'Node',
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
          await tester.pump(const Duration(milliseconds: 500));

          expect(
            find.text(infoLabel),
            findsOneWidget,
            reason: '$version/$locale missing translated Info tab',
          );
          expect(
            find.text(methodsLabel),
            findsOneWidget,
            reason: '$version/$locale missing translated Methods tab',
          );

          await tester.tap(find.text(methodsLabel));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
          await tester.pump(const Duration(milliseconds: 500));

          expect(
            find.textContaining('add_child'),
            findsWidgets,
            reason: '$version/$locale Methods tab did not render Node methods',
          );

          await tester.pumpWidget(const SizedBox());
          await tester.pump();
        }
      },
      timeout: const Timeout(Duration(minutes: 1)),
      skip: !hasAssets,
    );
  });
}
