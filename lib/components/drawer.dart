import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:godotclassreference/components/transient_scrollbar.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/constants/stored_values.dart';
import 'package:godotclassreference/helpers/language_names.dart';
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
  final ScrollController _drawerScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    settingsRepo = GetIt.I();
  }

  @override
  void dispose() {
    _drawerScrollController.dispose();
    super.dispose();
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

  Future<void> _pickVersion(BuildContext context, String currentVersion) async {
    final versions = List<String>.from(godotVersions)
      ..sort(
        (a, b) => (double.tryParse(b) ?? 0).compareTo(double.tryParse(a) ?? 0),
      );
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _PickerSheet(
        title: 'Godot Version',
        options: [
          for (final version in versions)
            _PickerOption(value: version, label: version),
        ],
        selectedValue: currentVersion,
      ),
    );
    if (selected == null || selected == currentVersion || !mounted) return;
    settingsRepo.saveSettings(
      settingsRepo.getGodotVersion()..stringValue = selected,
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const DocSeed()),
      (route) => false,
    );
  }

  Future<void> _pickTranslation(
    BuildContext context,
    String currentVersion,
    String currentTranslation,
  ) async {
    final available =
        storedValues.configContent.branchTranslations[currentVersion] ??
            const <String>[];
    final languages = List<String>.from(available)
      ..sort(
        (a, b) => translationDisplayName(a)
            .toLowerCase()
            .compareTo(translationDisplayName(b).toLowerCase()),
      );
    languages.remove('en');

    final selectedValue =
        languages.contains(currentTranslation) ? currentTranslation : 'en';
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _PickerSheet(
        title: 'Translation',
        options: [
          const _PickerOption(value: 'en', label: 'None'),
          for (final code in languages)
            _PickerOption(
              value: code,
              label: translationDisplayName(code),
            ),
        ],
        selectedValue: selectedValue,
      ),
    );
    if (selected == null || selected == currentTranslation || !mounted) return;
    settingsRepo.saveSettings(
      settingsRepo.getTranslation()..stringValue = selected,
    );
    setState(() {});
  }

  Future<void> _pickDefaultCodeLanguage(
    BuildContext context,
    String currentLanguage,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _PickerSheet(
        title: 'Default code language',
        options: const [
          _PickerOption(
            value: CodeLanguages.gdscript,
            label: 'GDScript',
          ),
          _PickerOption(
            value: CodeLanguages.csharp,
            label: 'C#',
          ),
        ],
        selectedValue: currentLanguage,
      ),
    );
    if (selected == null || selected == currentLanguage || !mounted) return;
    settingsRepo.saveSettings(
      settingsRepo.getDefaultCodeLanguage()..stringValue = selected,
    );
    setState(() {});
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
    final selectedValue =
        available.contains(currentTranslation) ? currentTranslation : 'en';
    final selectedLabel =
        selectedValue == 'en' ? 'None' : translationDisplayName(selectedValue);

    return ListTile(
      leading: const Icon(Icons.translate),
      title: const Text('Translation'),
      subtitle: Text(selectedLabel),
      trailing: const Icon(Icons.chevron_right),
      onTap: () =>
          _pickTranslation(context, currentVersion, currentTranslation),
    );
  }

  @override
  Widget build(BuildContext context) {
    final version =
        settingsRepo.getGodotVersion().stringValue ?? godotVersions.last;
    final translation = settingsRepo.getTranslation().stringValue ?? 'en';
    final isDark = settingsRepo.getIsDarkMode().boolValue == true;
    final isMonospace = settingsRepo.getMonospace().boolValue == true;
    final defaultCodeLanguage =
        settingsRepo.getDefaultCodeLanguage().stringValue ??
            CodeLanguages.gdscript;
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
        child: TransientScrollbar(
          controller: _drawerScrollController,
          child: ListView(
            controller: _drawerScrollController,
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
                            Colors.black
                                .withValues(alpha: isDark ? 0.28 : 0.16),
                            Colors.transparent,
                            Colors.black
                                .withValues(alpha: isDark ? 0.42 : 0.24),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.compare_arrows),
                title: const Text('Godot Version'),
                subtitle: Text(
                  godotVersions.contains(version)
                      ? version
                      : godotVersions.last,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _pickVersion(context, version),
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
                leading: const Icon(Icons.code),
                title: const Text('Default code language'),
                subtitle: Text(CodeLanguages.label(defaultCodeLanguage)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _pickDefaultCodeLanguage(
                  context,
                  defaultCodeLanguage,
                ),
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
      ),
    );
  }
}

class _PickerOption {
  final String value;
  final String label;

  const _PickerOption({required this.value, required this.label});
}

class _PickerSheet extends StatefulWidget {
  final String title;
  final List<_PickerOption> options;
  final String selectedValue;

  const _PickerSheet({
    required this.title,
    required this.options,
    required this.selectedValue,
  });

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.72,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(widget.title, style: theme.textTheme.titleLarge),
            ),
            Flexible(
              child: TransientScrollbar(
                controller: _scrollController,
                child: ListView(
                  controller: _scrollController,
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 8),
                  children: [
                    for (final option in widget.options)
                      ListTile(
                        selected: option.value == widget.selectedValue,
                        title: Text(option.label),
                        trailing: option.value == widget.selectedValue
                            ? Icon(Icons.check, color: scheme.primary)
                            : null,
                        onTap: () => Navigator.of(context).pop(option.value),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
