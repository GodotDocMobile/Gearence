import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/constants/stored_values.dart';
import 'package:godotclassreference/isar/manager/settings_repository.dart';
import 'package:godotclassreference/screens/doc_seed.dart';
import 'package:godotclassreference/screens/set_font_size.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class GCRDrawer extends StatefulWidget {
  const GCRDrawer({super.key});

  @override
  State<GCRDrawer> createState() => GCRDrawerState();
}

class GCRDrawerState extends State<GCRDrawer> {
  late SettingsRepository settingsRepo;

  @override
  void initState() {
    super.initState();
    settingsRepo = GetIt.I();
  }

  Future<void> showAboutDialog() {
    final packageInfo = GetIt.I<PackageInfo>();
    final updateDate = storedValues.configContent.updateDate ?? 'Unknown';
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        final scheme = theme.colorScheme;
        return AlertDialog(
          title: const Text('About Gearence'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Offline Godot class reference.',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              Text(
                'Version',
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(packageInfo.version, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 12),
              Text(
                'Documentation updated',
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(updateDate, style: theme.textTheme.bodyLarge),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final url =
                    Uri.parse('https://github.com/GodotDocMobile/Gearence');
                Navigator.of(dialogContext).pop();
                final launched = await launchUrl(url);
                if (!launched) {
                  debugPrint('Could not launch $url');
                }
              },
              icon: const Icon(Icons.open_in_new, size: 18),
              label: const Text('View source'),
            ),
          ],
        );
      },
    );
  }

  Widget _selectTranslation(
    BuildContext context,
    String currentVersion,
    String currentTranslation,
  ) {
    if ((double.tryParse(currentVersion) ?? 0) < 3.4) {
      return const SizedBox.shrink();
    }
    final available =
        storedValues.configContent.branchTranslations[currentVersion] ??
            const <String>[];
    final languages = List<String>.from(available)
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    languages.remove('en');

    final selectedValue =
        languages.contains(currentTranslation) ? currentTranslation : 'en';

    return MergeSemantics(
      child: ListTile(
        leading: const Icon(Icons.translate),
        title: const Text('Translation'),
        trailing: Semantics(
          onTapHint: 'Select translated language',
          child: DropdownButton<String>(
            value: selectedValue,
            items: [
              const DropdownMenuItem(
                value: 'en',
                child: Text('None'),
              ),
              ...languages.map(
                (language) => DropdownMenuItem<String>(
                  value: language,
                  child: Text(language),
                ),
              ),
            ],
            onChanged: (value) {
              if (value == null || value == currentTranslation) return;
              settingsRepo.saveSettings(
                settingsRepo.getTranslation()..stringValue = value,
              );
              setState(() {});
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final version =
        settingsRepo.getGodotVersion().stringValue ?? godotVersions.last;
    final translation = settingsRepo.getTranslation().stringValue ?? 'en';
    final isDark = settingsRepo.getIsDarkMode().boolValue == true;
    final isMonospace = settingsRepo.getMonospace().boolValue == true;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final drawerWidth = math.min(360.0, screenWidth * 0.9);

    final baseOverlay =
        isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
    final drawerOverlay = baseOverlay.copyWith(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: drawerOverlay,
      child: Drawer(
        width: drawerWidth,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Semantics(
              label: 'Gearence, Godot class reference',
              image: true,
              child: ExcludeSemantics(
                child: DrawerHeader(
                  padding: EdgeInsets.zero,
                  decoration: const BoxDecoration(
                    color: Color(0xFF303d68),
                    image: DecorationImage(
                      image: AssetImage('project_assets/drawer_header.png'),
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: isDark ? 0.28 : 0.16),
                          Colors.transparent,
                          Colors.black.withValues(alpha: isDark ? 0.42 : 0.24),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            MergeSemantics(
              child: ListTile(
                leading: const Icon(Icons.compare_arrows),
                title: const Text('Godot Version'),
                trailing: Semantics(
                  onTapHint: 'Change Godot version',
                  child: DropdownButton<String>(
                    value: godotVersions.contains(version)
                        ? version
                        : godotVersions.last,
                    items: godotVersions
                        .map(
                          (item) => DropdownMenuItem<String>(
                            value: item,
                            child: Text(item),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null || value == version) return;
                      settingsRepo.saveSettings(
                        settingsRepo.getGodotVersion()..stringValue = value,
                      );
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const DocSeed()),
                        (route) => false,
                      );
                    },
                  ),
                ),
              ),
            ),
            _selectTranslation(context, version, translation),
            SwitchListTile(
              secondary: const Icon(Icons.brightness_6),
              title: const Text('Dark theme'),
              value: isDark,
              onChanged: (value) {
                settingsRepo.saveSettings(
                  settingsRepo.getIsDarkMode()..boolValue = value,
                );
                setState(() {});
              },
            ),
            ListTile(
              leading: const Icon(Icons.text_fields),
              title: const Text('Text size'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                navigator.push(
                  MaterialPageRoute(builder: (_) => const SetFontSize()),
                );
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.font_download_outlined),
              title: const Text('Monospace font'),
              value: isMonospace,
              onChanged: (value) {
                settingsRepo.saveSettings(
                  settingsRepo.getMonospace()..boolValue = value,
                );
                setState(() {});
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('About'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).pop();
                showAboutDialog();
              },
            ),
          ],
        ),
      ),
    );
  }
}
