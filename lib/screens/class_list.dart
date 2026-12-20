import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';
import 'package:godotclassreference/components/default_class_icon.dart';
import 'package:godotclassreference/components/drawer.dart';
import 'package:godotclassreference/components/node_tag.dart';
import 'package:godotclassreference/components/svg_icon.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/helpers/language_names.dart';
import 'package:godotclassreference/helpers/semantic_helpers.dart';
import 'package:godotclassreference/isar/manager/class_repository.dart';
import 'package:godotclassreference/isar/manager/settings_repository.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:godotclassreference/isar/schema/user_setting.dart';
import 'package:godotclassreference/screens/class_detail.dart';
import 'package:godotclassreference/screens/class_filter_screen.dart';
import 'package:godotclassreference/screens/search.dart';
import 'package:godotclassreference/theme/app_settings_scope.dart';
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

  final ScrollController _listScrollController = ScrollController();
  Map<String, int> _letterStarts = {};
  List<String> _alphabet = [];
  String? _extentCacheConfig;
  final Map<String, double> _rowExtentCache = {};

  @override
  void initState() {
    super.initState();
    docsIsar = GetIt.I(instanceName: MetadataKeys.docsIsarKey);
    settingsRepo = GetIt.instance<SettingsRepository>();
    startUp();
  }

  Future<Map<String, String>> _loadIcons() async {
    // Fetch all icons into memory once. Godot has ~500-1000 icons,
    // which fits easily in RAM (strings are small).
    final allIcons = await docsIsar.godotIcons.where().findAllAsync();
    return {for (var icon in allIcons) icon.fileName: icon.content};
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

  Future<void> startUp() async {
    _loadFilterSettings();
    final iconsFuture = _loadIcons();
    final repoFuture = ClassRepository.isInitialized
        ? Future<void>.value()
        : ClassRepository.init(docsIsar);

    await repoFuture;
    final icons = await iconsFuture;
    if (!mounted) return;

    setState(() {
      _iconCache = icons;
      _applyFilterToState();
      _isReady = true;
    });
  }

  void _applyFilterToState() {
    classes = ClassRepository.getFiltered(
      enabledTypes,
      parent: parentFilter.isEmpty ? null : parentFilter,
    );
    _rebuildAlphabet();
  }

  void _rebuildAlphabet() {
    final starts = <String, int>{};
    for (var i = 0; i < classes.length; i++) {
      final name = classes[i].name ?? '';
      final first = name.isEmpty ? '#' : name[0].toUpperCase();
      final code = first.codeUnitAt(0);
      final letter = code >= 65 && code <= 90 ? first : '#';
      starts.putIfAbsent(letter, () => i);
    }
    _letterStarts = starts;
    _alphabet = starts.keys.toList()
      ..sort((a, b) {
        if (a == '#') return -1;
        if (b == '#') return 1;
        return a.compareTo(b);
      });
  }

  void _refreshList() {
    if (!mounted) return;
    setState(() {
      _applyFilterToState();
    });
  }

  double _baseRowHeight(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1.0);
    return 57.0 + 8.0 * scale;
  }

  TextStyle _classTitleStyle(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = Theme.of(context)
        .textTheme
        .bodyMedium!
        .copyWith(color: scheme.onSurface);
    return monoOptionalStyle(context, baseStyle: base);
  }

  double _nodeTagWidth(ClassContent x) {
    if (x.nodeType == classNodeType.None) return 0;
    final label = tagName[x.nodeType] ?? 'Node';
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontSize: 12,
          height: 1.1,
          letterSpacing: 0.2,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout();
    final textWidth = painter.width;
    painter.dispose();
    // NodeTag has horizontal padding 7 + border 1 on each side and a
    // minWidth of 50. Reserve a few extra pixels so wrapped titles never
    // overflow their measured extent.
    return math.max(50.0, textWidth + 18.0) + 16.0;
  }

  double _rowExtentFor(
    BuildContext context,
    ClassContent x,
    double crossExtent,
    TextStyle titleStyle,
  ) {
    final scaler = MediaQuery.textScalerOf(context);
    final configKey =
        '${titleStyle.fontFamily ?? '-'}|${scaler.scale(1.0).toStringAsFixed(3)}|${crossExtent.toStringAsFixed(2)}';
    if (_extentCacheConfig != configKey) {
      _extentCacheConfig = configKey;
      _rowExtentCache.clear();
    }
    final key = '${x.name}|${x.nodeType.index}';
    final cached = _rowExtentCache[key];
    if (cached != null) return cached;

    // ListTile layout: card margin 8 + horizontal content padding 32 +
    // leading 40 + title gap 16 = 96. A trailing NodeTag also reserves
    // its width plus the ListTile title gap.
    final trailingReserve =
        x.nodeType == classNodeType.None ? 0.0 : _nodeTagWidth(x);
    final titleWidth = math.max(1.0, crossExtent - 96.0 - trailingReserve);
    final painter = TextPainter(
      text: TextSpan(text: x.name ?? '', style: titleStyle),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: titleWidth);
    final titleHeight = painter.height;
    painter.dispose();

    final rowExtent = math.max(
      _baseRowHeight(context),
      math.max(56.0, titleHeight + 8.0) + 8.0,
    );
    _rowExtentCache[key] = rowExtent;
    return rowExtent;
  }

  void _jumpToOffset(double offset) {
    if (!_listScrollController.hasClients) return;
    final position = _listScrollController.position;
    final target = offset.clamp(0.0, position.maxScrollExtent).toDouble();
    _listScrollController.jumpTo(target);
  }

  @override
  void dispose() {
    _listScrollController.dispose();
    super.dispose();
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_listScrollController.hasClients) {
        _listScrollController.jumpTo(0);
      }
    });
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

    return MediaQuery(
      data: scaledMediaQueryData(context),
      child: Builder(
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          final scope = AppSettingsScope.maybeOf(context);
          final currentVersion = scope?.version ??
              settingsRepo.getGodotVersion().stringValue ??
              godotVersions.last;
          final translation = scope?.translation ??
              settingsRepo.getTranslation().stringValue ??
              'en';
          final versionNumber = double.tryParse(currentVersion);
          final showTranslation = versionNumber != null &&
              versionNumber >= 3.4 &&
              translation != 'en';
          final totalClasses = ClassRepository.getClassList().length;
          final subtitleParts = <String>[
            _hasActiveFilters
                ? '${classes.length} of $totalClasses classes'
                : '$totalClasses classes',
            if (showTranslation) translationDisplayName(translation),
          ];
          final subtitle = subtitleParts.join(' · ');
          final titleStyle = _classTitleStyle(context);

          // AppBar clamps title scaling to 1.34; match that when measuring so
          // the toolbar can grow if the subtitle needs to wrap.
          final appBarTextScaler =
              MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.34);
          final baseAppBarTitleStyle = Theme.of(context).textTheme.titleLarge ??
              const TextStyle(fontSize: 22);
          final appBarTitleStyle =
              baseAppBarTitleStyle.copyWith(color: scheme.onSurface);
          final appBarSubtitleStyle = baseAppBarTitleStyle.copyWith(
            color: scheme.onSurfaceVariant,
            fontSize: 12,
          );
          final appBarTitleWidth =
              math.max(80.0, MediaQuery.sizeOf(context).width - 172.0);
          double measureAppBarTextHeight(String text, TextStyle style) {
            final painter = TextPainter(
              text: TextSpan(text: text, style: style),
              textDirection: TextDirection.ltr,
              textScaler: appBarTextScaler,
            )..layout(maxWidth: appBarTitleWidth);
            final height = painter.height;
            painter.dispose();
            return height;
          }

          final appBarToolbarHeight = math.max(
            kToolbarHeight,
            measureAppBarTextHeight(
                  'Godot v$currentVersion',
                  appBarTitleStyle,
                ) +
                measureAppBarTextHeight(subtitle, appBarSubtitleStyle) +
                8.0,
          );

          return Scaffold(
            drawer: GCRDrawer(),
            appBar: AppBar(
              toolbarHeight: appBarToolbarHeight,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Godot v$currentVersion',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: appBarTitleStyle,
                  ),
                  Text(
                    subtitle,
                    softWrap: true,
                    overflow: TextOverflow.visible,
                    style: appBarSubtitleStyle,
                  ),
                ],
              ),
              actions: <Widget>[
                IconButton(
                  tooltip: 'Filter classes shown on the list',
                  icon: Badge(
                    isLabelVisible: _activeFilterCount > 0,
                    backgroundColor: scheme.primary,
                    textColor: scheme.onPrimary,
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
                            builder: (context) => const SearchScreen()));
                  },
                )
              ],
            ),
            body: Column(
              children: [
                _buildActiveFiltersBar(context),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final listWidth = math.max(
                        0.0,
                        constraints.maxWidth - 22.0,
                      );
                      final offsets = List<double>.filled(
                        classes.length + 1,
                        0.0,
                      );
                      for (var i = 0; i < classes.length; i++) {
                        offsets[i + 1] = offsets[i] +
                            _rowExtentFor(
                              context,
                              classes[i],
                              listWidth,
                              titleStyle,
                            );
                      }
                      final totalExtent = offsets.last;
                      final letterOffsets = <String, double>{
                        for (final letter in _alphabet)
                          if (_letterStarts[letter] != null)
                            letter: offsets[_letterStarts[letter]!],
                      };

                      return Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 22),
                            child: ScrollbarTheme(
                              data: ScrollbarTheme.of(context).copyWith(
                                thumbColor: WidgetStatePropertyAll(
                                    scheme.primary.withValues(alpha: 0.65)),
                                trackColor: WidgetStatePropertyAll(scheme
                                    .outlineVariant
                                    .withValues(alpha: 0.25)),
                              ),
                              child: Scrollbar(
                                controller: _listScrollController,
                                thumbVisibility: true,
                                trackVisibility: true,
                                interactive: true,
                                thickness: 6,
                                radius: const Radius.circular(8),
                                child: ListView.custom(
                                  controller: _listScrollController,
                                  itemExtentBuilder: (index, dimensions) {
                                    if (index < 0 || index >= classes.length) {
                                      return null;
                                    }
                                    return offsets[index + 1] - offsets[index];
                                  },
                                  childrenDelegate: _ClassListChildDelegate(
                                    childCount: classes.length,
                                    totalExtent: totalExtent,
                                    builder: (context, index) {
                                      final x = classes[index];
                                      final svg = x.svgFileName == null
                                          ? null
                                          : _iconCache[x.svgFileName];
                                      return Card(
                                        margin: const EdgeInsets.all(4),
                                        child: Semantics(
                                          label: getSpacedClassName(x.name!),
                                          onTapHint: 'Read class detail',
                                          child: ListTile(
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                    horizontal: 16),
                                            leading: svg != null
                                                ? SvgIcon(svgContent: svg)
                                                : const DefaultClassIcon(),
                                            title: Semantics(
                                              excludeSemantics: true,
                                              child: Text(
                                                x.name!,
                                                softWrap: true,
                                                style: titleStyle,
                                              ),
                                            ),
                                            onTap: () {
                                              Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) =>
                                                        ClassDetail(
                                                            className: x.name!),
                                                  ));
                                            },
                                            trailing:
                                                x.nodeType == classNodeType.None
                                                    ? null
                                                    : NodeTag(classContent: x),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_alphabet.isNotEmpty)
                            Positioned(
                              right: 0,
                              top: 4,
                              bottom: 4,
                              width: 22,
                              child: _AlphabetJumpRail(
                                letters: _alphabet,
                                letterOffsets: letterOffsets,
                                totalExtent: totalExtent,
                                onChanged: (letter) {
                                  final offset = letterOffsets[letter];
                                  if (offset != null) _jumpToOffset(offset);
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AlphabetJumpRail extends StatelessWidget {
  static const double _labelHeight = 14.0;
  static const double _minGap = 15.0;
  static const double _minThumbLength = 48.0;
  static const double _railInset = 4.0;

  final List<String> letters;
  final Map<String, double> letterOffsets;
  final double totalExtent;
  final ValueChanged<String> onChanged;

  const _AlphabetJumpRail({
    required this.letters,
    required this.letterOffsets,
    required this.totalExtent,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MediaQuery(
      data: nonScaledMediaQueryData(context),
      child: Semantics(
        container: true,
        label: 'Alphabetical index. Drag vertically to jump to a letter.',
        child: LayoutBuilder(
          builder: (context, constraints) {
            final padding = MediaQuery.paddingOf(context);
            final height = constraints.maxHeight;
            if (height <= 0) return const SizedBox.shrink();

            // Match the Material scrollbar's thumb travel so the thumb parks
            // at the same height as the letter you jump to.
            final stackHeight = height + _railInset * 2;
            final trackExtent = math.max(1.0, stackHeight - padding.vertical);
            final maxScroll = math.max(1.0, totalExtent - trackExtent);
            final visibleFraction =
                (trackExtent / math.max(1.0, totalExtent)).clamp(0.0, 1.0);
            final thumbExtent = math.min(
              trackExtent,
              math.max(_minThumbLength, trackExtent * visibleFraction),
            );

            final rawPositions = <double>[];
            for (final letter in letters) {
              final offset = (letterOffsets[letter] ?? 0.0)
                  .clamp(0.0, maxScroll)
                  .toDouble();
              final fraction = maxScroll <= 0 ? 0.0 : offset / maxScroll;
              final thumbTop =
                  padding.top + fraction * (trackExtent - thumbExtent);
              rawPositions.add(thumbTop - _railInset);
            }

            // Keep labels above/below the rail and prevent overlaps where
            // several rare starting letters sit next to each other.
            final half = _labelHeight / 2;
            final minY = half;
            final maxY = math.max(minY, height - half);
            final gap = rawPositions.length <= 1
                ? _minGap
                : math.min(
                    _minGap,
                    (maxY - minY) / (rawPositions.length - 1),
                  );
            final positions = List<double>.from(rawPositions);
            for (var i = 0; i < positions.length; i++) {
              final lowerBound = i == 0 ? minY : positions[i - 1] + gap;
              if (positions[i] < lowerBound) {
                positions[i] = lowerBound;
              }
            }
            if (positions.isNotEmpty && positions.last > maxY) {
              positions[positions.length - 1] = maxY;
              for (var i = positions.length - 2; i >= 0; i--) {
                final upperBound = positions[i + 1] - gap;
                if (positions[i] > upperBound) {
                  positions[i] = math.max(minY, upperBound);
                }
              }
            }

            void handle(Offset localPosition) {
              if (letters.isEmpty) return;
              var bestIndex = 0;
              var bestDistance = double.infinity;
              for (var i = 0; i < positions.length; i++) {
                final distance = (localPosition.dy - positions[i]).abs();
                if (distance < bestDistance) {
                  bestDistance = distance;
                  bestIndex = i;
                }
              }
              onChanged(letters[bestIndex]);
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) => handle(details.localPosition),
              onVerticalDragStart: (details) => handle(details.localPosition),
              onVerticalDragUpdate: (details) => handle(details.localPosition),
              child: ExcludeSemantics(
                child: Stack(
                  children: [
                    for (var i = 0; i < letters.length; i++)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: positions[i] - half,
                        height: _labelHeight,
                        child: Center(
                          child: Text(
                            letters[i],
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.0,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ClassListChildDelegate extends SliverChildBuilderDelegate {
  final double totalExtent;

  const _ClassListChildDelegate({
    required Widget? Function(BuildContext, int) builder,
    int? childCount,
    required this.totalExtent,
  }) : super(builder, childCount: childCount);

  @override
  double? estimateMaxScrollOffset(
    int firstIndex,
    int lastIndex,
    double leadingScrollOffset,
    double trailingScrollOffset,
  ) {
    return totalExtent;
  }
}
