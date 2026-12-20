import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:godotclassreference/components/default_class_icon.dart';
import 'package:godotclassreference/components/drawer.dart';
import 'package:godotclassreference/components/node_tag.dart';
import 'package:godotclassreference/components/svg_icon.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/helpers/sematic_helpers.dart';
import 'package:godotclassreference/isar/manager/class_repository.dart';
import 'package:godotclassreference/isar/manager/settings_repository.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:godotclassreference/isar/schema/user_setting.dart';
import 'package:godotclassreference/screens/class_detail.dart';
import 'package:godotclassreference/screens/class_filter_screen.dart';
import 'package:godotclassreference/screens/search.dart';
import 'package:godotclassreference/theme/themes.dart';
import 'package:isar_plus/isar_plus.dart';

class ClassList extends StatefulWidget {
  const ClassList({super.key});

  @override
  State<ClassList> createState() => _ClassListState();
}

class _ClassListState extends State<ClassList> {
  late Isar docsIsar;
  late SettingsRepository settingsRepo;
  List<ClassContent> classes = [];
  Map<String, String> _iconCache = {};

  // Enabled node-type categories (classNodeType.index values).
  List<int> enabledTypes = [];
  // Optional ancestor filter; empty means all classes.
  String parentFilter = '';
  late UserSetting filterRecord;
  late UserSetting parentFilterRecord;
  bool _isReady = false;

  @override
  void initState() {
    super.initState();
    docsIsar = GetIt.I(instanceName: MetadataKeys.docsIsarKey);
    settingsRepo = GetIt.instance<SettingsRepository>();
    startUp();
  }

  void _loadIcons() async {
    // Fetch all icons into memory once. Godot has ~500-1000 icons,
    // which fits easily in RAM (strings are small).
    final allIcons = await docsIsar.godotIcons.where().findAllAsync();

    if (mounted) {
      setState(() {
        _iconCache = {for (var icon in allIcons) icon.fileName: icon.content};
      });
    }
  }

  List<int> _parseEnabledTypes(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    final typeCount = classNodeType.values.length;
    return raw
        .split(',')
        .map((s) => int.tryParse(s.trim()))
        .whereType<int>()
        .where((i) => i >= 0 && i < typeCount)
        .toSet()
        .toList()
      ..sort();
  }

  void _loadFilterSettings() {
    filterRecord = settingsRepo.getEnabledNodeTypes();
    enabledTypes = _parseEnabledTypes(filterRecord.stringValue);
    parentFilterRecord = settingsRepo.getClassParentFilter();
    parentFilter = parentFilterRecord.stringValue?.trim() ?? '';
  }

  void startUp() async {
    _loadFilterSettings();
    _loadIcons();

    if (!ClassRepository.isInitialized) {
      await ClassRepository.init(docsIsar);
    }

    _refreshList();

    if (mounted) {
      setState(() => _isReady = true);
    }
  }

  void _refreshList() {
    if (!mounted) return;
    setState(() {
      classes = ClassRepository.getFiltered(
        enabledTypes,
        parent: parentFilter.isEmpty ? null : parentFilter,
      );
    });
  }

  List<int> get _allTypeIndices =>
      classNodeType.values.map((e) => e.index).toList()..sort();

  int get _activeFilterCount =>
      (classNodeType.values.length - enabledTypes.length) +
      (parentFilter.isNotEmpty ? 1 : 0);

  bool get _hasActiveFilters => _activeFilterCount > 0;

  void _saveCategoryFilter() {
    filterRecord.stringValue = enabledTypes.join(',');
    settingsRepo.saveSettings(filterRecord);
  }

  void _saveParentFilter() {
    parentFilterRecord.stringValue = parentFilter;
    settingsRepo.saveSettings(parentFilterRecord);
  }

  void _clearParentFilter() {
    parentFilter = '';
    _saveParentFilter();
    _refreshList();
  }

  void _resetCategories() {
    enabledTypes = _allTypeIndices;
    _saveCategoryFilter();
    _refreshList();
  }

  void _resetAllFilters() {
    parentFilter = '';
    enabledTypes = _allTypeIndices;
    _saveParentFilter();
    _saveCategoryFilter();
    _refreshList();
  }

  Future<void> _openFilterScreen() async {
    final result = await Navigator.of(context).push<ClassFilterResult>(
      MaterialPageRoute(
        builder: (_) => ClassFilterScreen(
          initialEnabledTypes: enabledTypes,
          initialParentFilter: parentFilter,
        ),
      ),
    );
    if (result == null || !mounted) return;
    enabledTypes = result.enabledTypes.toList()..sort();
    parentFilter = result.parentFilter;
    _saveCategoryFilter();
    _saveParentFilter();
    _refreshList();
  }

  Widget _buildActiveFiltersBar(BuildContext context) {
    if (!_hasActiveFilters) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      color: scheme.surfaceContainerLow,
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (parentFilter.isNotEmpty)
                  InputChip(
                    label: Text('Inherits: $parentFilter'),
                    onDeleted: _clearParentFilter,
                  ),
                if (enabledTypes.length != classNodeType.values.length)
                  InputChip(
                    label: Text(
                        '${enabledTypes.length} of ${classNodeType.values.length} categories'),
                    onDeleted: _resetCategories,
                  ),
              ],
            ),
          ),
          TextButton(
            onPressed: _resetAllFilters,
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isReady) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return StreamBuilder(
        stream: settingsRepo.watchAllSettings(),
        builder: (context, asyncSnapshot) {
          final currentVersion = settingsRepo.getGodotVersion().stringValue!;

          final curLocale = Localizations.localeOf(context);
          String langValue = curLocale.languageCode;
          if (curLocale.countryCode != null || curLocale.scriptCode != null) {
            langValue += '_${curLocale.countryCode ?? curLocale.scriptCode}';
          }
          return MediaQuery(
              data: scaledMediaQueryData(context),
              child: Scaffold(
                drawer: GCRDrawer(),
                appBar: AppBar(
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Godot v" + currentVersion + " classes"),
                      double.parse(currentVersion) >= 3.4 && langValue != 'en'
                          ? Text(
                              "Translation: " + langValue,
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontSize: 13,
                              ),
                            )
                          : const SizedBox()
                    ],
                  ),
                  actions: <Widget>[
                    IconButton(
                      tooltip: 'Filter classes shown on the list',
                      icon: Badge(
                        isLabelVisible: _activeFilterCount > 0,
                        label: Text('$_activeFilterCount'),
                        child: const Icon(Icons.filter_alt_outlined),
                      ),
                      onPressed: _openFilterScreen,
                    ),
                    IconButton(
                      tooltip: 'Search',
                      icon: const Icon(Icons.search),
                      onPressed: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (context) => SearchScreen()));
                      },
                    )
                  ],
                ),
                body: Column(
                  children: [
                    _buildActiveFiltersBar(context),
                    Expanded(
                      child: ListView.builder(
                        itemCount: classes.length,
                        itemBuilder: (context, index) {
                          final x = classes[index];
                          return Card(
                            child: Semantics(
                              label: getSpacedClassName(x.name!),
                              onTapHint: 'Read class detail',
                              child: ListTile(
                                leading: (x.svgFileName != null &&
                                        _iconCache.containsKey(x.svgFileName))
                                    ? SvgIcon(
                                        svgContent: _iconCache[x.svgFileName]!)
                                    : const DefaultClassIcon(),
                                title: Semantics(
                                  excludeSemantics: true,
                                  child: Text(
                                    x.name!,
                                    style: monoOptionalStyle(context),
                                  ),
                                ),
                                onTap: () {
                                  Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            ClassDetail(className: x.name!),
                                      ));
                                },
                                trailing: x.nodeType == classNodeType.None
                                    ? null
                                    : NodeTag(classContent: x),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ));
        });
  }
}
