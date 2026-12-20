import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/isar/manager/class_repository.dart';
import 'package:godotclassreference/isar/manager/settings_repository.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:godotclassreference/isar/services/isar_open.dart';
import 'package:godotclassreference/screens/class_list.dart';
import 'package:godotclassreference/theme/themes.dart';
import 'package:isar_plus/isar_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class DocSeed extends StatefulWidget {
  const DocSeed({super.key});

  @override
  State<DocSeed> createState() => _DocSeedState();
}

class _DocSeedState extends State<DocSeed> {
  String statusMessage = '';
  String? _loadingVersion;
  bool _isStarted = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      startInitialization();
    });
  }

  void _setStatus(String message) {
    if (!mounted) return;
    setState(() => statusMessage = message);
  }

  Future<void> _closeExistingDocsIsar() async {
    if (!GetIt.I.isRegistered<Isar>(instanceName: MetadataKeys.docsIsarKey)) {
      return;
    }
    final Isar openedIsar =
        GetIt.I<Isar>(instanceName: MetadataKeys.docsIsarKey);
    await GetIt.I.unregister<Isar>(
      instance: openedIsar,
      instanceName: MetadataKeys.docsIsarKey,
    );
    await openedIsar.close();
  }

  Future<void> startInitialization() async {
    if (_isStarted) return;
    _isStarted = true;

    try {
      if (mounted) {
        setState(() {
          _failed = false;
          statusMessage = 'Checking documentation...';
        });
      }

      ClassRepository.clear();

      final settingsRepo = GetIt.I<SettingsRepository>();
      final dir = await getApplicationDocumentsDirectory();
      final godotVersion = settingsRepo.getGodotVersion().stringValue!;
      final packageInfo = GetIt.I<PackageInfo>();
      _loadingVersion = godotVersion;

      // Close any previously opened docs database before swapping versions or
      // overwriting an outdated local copy.
      await _closeExistingDocsIsar();

      // Clean formatting for filename
      final docIsarFileName = 'godot_${godotVersion.replaceAll('.', '_')}';
      final localDbFile = File('${dir.path}/$docIsarFileName.isar');

      final localDBVerSetting = settingsRepo.getLocalDBVersion(godotVersion);
      final int localBuild =
          int.tryParse(localDBVerSetting.stringValue ?? '0') ?? 0;
      final int currentBuild = int.parse(packageInfo.buildNumber);

      bool needsCopy = !localDbFile.existsSync() || currentBuild > localBuild;

      if (needsCopy) {
        _setStatus('Optimizing Godot $godotVersion library...');

        // 1. Copy the bundled database bytes.
        final data = await rootBundle.load('assets/$docIsarFileName.isar');
        // writeAsBytes can be slow for 110MB, using flush: true is safer
        await localDbFile.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          flush: true,
        );

        // 2. Update the version in the settings repository.
        localDBVerSetting.stringValue = packageInfo.buildNumber;
        settingsRepo.saveSettings(localDBVerSetting);
      }

      // 3. Open the instance.
      _setStatus('Opening database...');
      final docIsar = await openIsarSafe(
        schemas: [
          ClassContentSchema,
          GodotIconSchema,
          TranslationSchema,
        ],
        directory: dir.path,
        name: docIsarFileName, // Constant name for the app
        inspector: true,
      );

      // 4. Register with GetIt.
      GetIt.I.registerSingleton<Isar>(docIsar,
          instanceName: MetadataKeys.docsIsarKey);

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const ClassList()),
        );
      }
    } catch (e) {
      debugPrint('Seed Error: $e');
      if (mounted) {
        setState(() {
          _failed = true;
          statusMessage = 'Initialization failed: $e';
        });
      }
    }
  }

  void _retry() {
    if (!mounted) return;
    setState(() {
      _isStarted = false;
      _failed = false;
      statusMessage = '';
    });
    startInitialization();
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: scaledMediaQueryData(context),
      child: Builder(
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          final title = _failed
              ? 'Could not load documentation'
              : _loadingVersion == null
                  ? 'Loading documentation'
                  : 'Loading Godot $_loadingVersion docs';
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_failed)
                        Icon(Icons.error_outline, size: 48, color: scheme.error)
                      else
                        const CircularProgressIndicator(),
                      const SizedBox(height: 20),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (statusMessage.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          statusMessage,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                      if (_failed) ...[
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _retry,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
