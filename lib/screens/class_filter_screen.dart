import 'package:material_ui/material_ui.dart';

import 'package:godotclassreference/isar/manager/class_repository.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:godotclassreference/theme/themes.dart';

class ClassFilterResult {
  final List<int> enabledTypes;
  final String parentFilter;

  const ClassFilterResult({
    required this.enabledTypes,
    required this.parentFilter,
  });
}

ScrollbarThemeData _appScrollbarTheme(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return ScrollbarTheme.of(context).copyWith(
    thumbColor: WidgetStatePropertyAll(scheme.primary.withValues(alpha: 0.65)),
    trackColor:
        WidgetStatePropertyAll(scheme.outlineVariant.withValues(alpha: 0.25)),
  );
}

class ClassFilterScreen extends StatefulWidget {
  final List<int> initialEnabledTypes;
  final String initialParentFilter;

  const ClassFilterScreen({
    super.key,
    required this.initialEnabledTypes,
    required this.initialParentFilter,
  });

  @override
  State<ClassFilterScreen> createState() => _ClassFilterScreenState();
}

class _ClassFilterScreenState extends State<ClassFilterScreen> {
  late Set<int> _enabledTypes;
  late String _parentFilter;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _enabledTypes = widget.initialEnabledTypes.toSet();
    _parentFilter = widget.initialParentFilter.trim();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  int get _matchCount {
    return ClassRepository.getFiltered(
      _enabledTypes.toList(),
      parent: _parentFilter.isEmpty ? null : _parentFilter,
    ).length;
  }

  List<int> get _allTypeIndices =>
      classNodeType.values.map((e) => e.index).toList()..sort();

  void _resetCategories() {
    setState(() {
      _enabledTypes = _allTypeIndices.toSet();
    });
  }

  void _resetAll() {
    setState(() {
      _enabledTypes = _allTypeIndices.toSet();
      _parentFilter = '';
    });
  }

  Future<void> _pickParent() async {
    final selected = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ParentClassPickerScreen(current: _parentFilter),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _parentFilter = selected.trim();
    });
  }

  void _apply() {
    Navigator.of(context).pop(
      ClassFilterResult(
        enabledTypes: _enabledTypes.toList()..sort(),
        parentFilter: _parentFilter,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: scaledMediaQueryData(context),
      child: Builder(
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          final totalClasses = ClassRepository.getClassList().length;
          final matchCount = _matchCount;
          final visibleCategories = classNodeType.values.where((type) {
            if (_parentFilter.isEmpty) return true;
            return ClassRepository.countForType(
                  type,
                  parent: _parentFilter,
                ) >
                0;
          }).toList();

          final captionStyle = TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          );

          return Scaffold(
            appBar: AppBar(
              title: const Text('Filter Classes'),
            ),
            body: ScrollbarTheme(
              data: _appScrollbarTheme(context),
              child: Scrollbar(
                controller: _scrollController,
                thumbVisibility: true,
                trackVisibility: true,
                interactive: true,
                thickness: 6,
                radius: const Radius.circular(8),
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 28, 24),
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.filter_alt_outlined,
                            size: 20,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Showing $matchCount of $totalClasses classes',
                              style: TextStyle(
                                color: scheme.onSurface,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('PARENT CLASS', style: captionStyle),
                          const SizedBox(height: 8),
                          Material(
                            color: scheme.surfaceContainerLow,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: scheme.outlineVariant,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: _pickParent,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 11),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.account_tree_outlined,
                                      size: 20,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _parentFilter.isEmpty
                                            ? 'Any class'
                                            : _parentFilter,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: _parentFilter.isEmpty
                                              ? scheme.onSurfaceVariant
                                              : scheme.onSurface,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    if (_parentFilter.isNotEmpty)
                                      IconButton(
                                        tooltip: 'Clear parent filter',
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(Icons.close, size: 20),
                                        onPressed: () {
                                          setState(() {
                                            _parentFilter = '';
                                          });
                                        },
                                      ),
                                    Icon(
                                      Icons.expand_more,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _parentFilter.isEmpty
                                ? 'No parent class restriction.'
                                : 'Only classes inheriting from $_parentFilter (including itself).',
                            style: TextStyle(
                              color: scheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _parentFilter.isEmpty
                                ? 'CATEGORIES'
                                : 'CATEGORIES WITHIN ${_parentFilter.toUpperCase()}',
                            style: captionStyle,
                          ),
                        ),
                        TextButton(
                          onPressed: _resetCategories,
                          child: const Text('Reset categories'),
                        ),
                      ],
                    ),
                    ...visibleCategories.map((type) {
                      final isAvailable = ClassRepository.countForType(
                            type,
                            parent:
                                _parentFilter.isEmpty ? null : _parentFilter,
                          ) >
                          0;
                      final count = ClassRepository.countForType(
                        type,
                        parent: _parentFilter.isEmpty ? null : _parentFilter,
                      );
                      final isEnabled = _enabledTypes.contains(type.index);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: scheme.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: scheme.outlineVariant),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: SwitchListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 12),
                            title: Text(
                              filterName[type]!,
                              style: TextStyle(
                                color: isAvailable
                                    ? scheme.onSurface
                                    : scheme.onSurfaceVariant
                                        .withValues(alpha: 0.55),
                              ),
                            ),
                            subtitle: Text(
                              isAvailable ? '$count classes' : 'No classes',
                              style: TextStyle(
                                color: scheme.onSurfaceVariant
                                    .withValues(alpha: isAvailable ? 1 : 0.7),
                              ),
                            ),
                            value: isAvailable && isEnabled,
                            onChanged: isAvailable
                                ? (v) {
                                    setState(() {
                                      if (v) {
                                        _enabledTypes.add(type.index);
                                      } else {
                                        _enabledTypes.remove(type.index);
                                      }
                                    });
                                  }
                                : null,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: _resetAll,
                      child: const Text('Reset all'),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _apply,
                        child: Text(
                          'Apply ($matchCount)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _QuickScrollIndicator extends StatelessWidget {
  final double viewportDimension;
  final double maxScrollExtent;
  final double pixels;
  final Color color;
  final Color trackColor;

  const _QuickScrollIndicator({
    required this.viewportDimension,
    required this.maxScrollExtent,
    required this.pixels,
    required this.color,
    required this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    if (maxScrollExtent <= 0 || viewportDimension <= 0) {
      return const SizedBox.shrink();
    }
    final contentExtent = maxScrollExtent + viewportDimension;
    final progress = (pixels / maxScrollExtent).clamp(0.0, 1.0);
    return SizedBox(
      height: 5,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final trackWidth = constraints.maxWidth;
          final thumbWidth = (trackWidth * (viewportDimension / contentExtent))
              .clamp(24.0, trackWidth);
          final thumbLeft = (trackWidth - thumbWidth) * progress;
          return Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Positioned(
                left: thumbLeft,
                width: thumbWidth,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class ParentClassPickerScreen extends StatefulWidget {
  final String current;

  const ParentClassPickerScreen({super.key, required this.current});

  @override
  State<ParentClassPickerScreen> createState() =>
      _ParentClassPickerScreenState();
}

class _ParentClassPickerScreenState extends State<ParentClassPickerScreen> {
  final ScrollController _listController = ScrollController();
  final ScrollController _quickController = ScrollController();
  String _query = '';
  double _quickViewport = 0;
  double _quickMaxScroll = 0;
  double _quickPixels = 0;

  @override
  void initState() {
    super.initState();
    _quickController.addListener(_onQuickScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateQuickMetrics());
  }

  void _onQuickScroll() {
    if (!mounted || !_quickController.hasClients) return;
    _updateQuickMetrics();
  }

  void _updateQuickMetrics() {
    if (!mounted || !_quickController.hasClients) return;
    final position = _quickController.position;
    if (!position.hasContentDimensions) return;
    if (_quickViewport == position.viewportDimension &&
        _quickMaxScroll == position.maxScrollExtent &&
        _quickPixels == position.pixels) {
      return;
    }
    setState(() {
      _quickViewport = position.viewportDimension;
      _quickMaxScroll = position.maxScrollExtent;
      _quickPixels = position.pixels;
    });
  }

  @override
  void dispose() {
    _quickController.removeListener(_onQuickScroll);
    _listController.dispose();
    _quickController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final names = ClassRepository.getClassList()
        .map((c) => c.name!)
        .toList(growable: false);
    final quickParents = <String>[
      'Node',
      'Node2D',
      'Node3D',
      'Control',
      'Resource',
      'RefCounted',
      'EditorPlugin',
      'Object',
    ].where(names.contains).toList();
    final visible = _query.isEmpty
        ? names
        : names.where((n) => n.toLowerCase().contains(_query)).toList();

    return MediaQuery(
      data: scaledMediaQueryData(context),
      child: Builder(builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        final quickCaptionStyle = TextStyle(
          color: scheme.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        );
        return Scaffold(
          appBar: AppBar(
            title: const Text('Inherits from'),
          ),
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Choose one parent class. The list will include that class and every class that inherits from it. Counts show descendants including the class itself.',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search class',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _query = value.trim().toLowerCase();
                    });
                  },
                ),
                if (quickParents.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text('QUICK PICKS', style: quickCaptionStyle),
                      const Spacer(),
                      Text(
                        _quickMaxScroll > 0
                            ? 'Swipe for more →'
                            : 'Tap a chip to select',
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    container: true,
                    label: 'Quick parent picks, horizontally scrollable',
                    child: NotificationListener<ScrollMetricsNotification>(
                      onNotification: (notification) {
                        WidgetsBinding.instance
                            .addPostFrameCallback((_) => _updateQuickMetrics());
                        return false;
                      },
                      child: SingleChildScrollView(
                        controller: _quickController,
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: quickParents
                              .map((name) => Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ActionChip(
                                      label: Text(name),
                                      backgroundColor: name == widget.current
                                          ? scheme.primaryContainer
                                          : scheme.surfaceContainerLow,
                                      side: BorderSide(
                                        color: name == widget.current
                                            ? scheme.primary
                                            : scheme.outlineVariant,
                                      ),
                                      onPressed: () =>
                                          Navigator.of(context).pop(name),
                                    ),
                                  ))
                              .toList(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  _QuickScrollIndicator(
                    viewportDimension: _quickViewport,
                    maxScrollExtent: _quickMaxScroll,
                    pixels: _quickPixels,
                    color: scheme.primary,
                    trackColor: scheme.outlineVariant.withValues(alpha: 0.3),
                  ),
                ],
                const SizedBox(height: 8),
                Expanded(
                  child: ScrollbarTheme(
                    data: _appScrollbarTheme(context),
                    child: Scrollbar(
                      controller: _listController,
                      thumbVisibility: true,
                      trackVisibility: true,
                      interactive: true,
                      thickness: 6,
                      radius: const Radius.circular(8),
                      child: ListView.builder(
                        controller: _listController,
                        padding: const EdgeInsets.only(right: 12),
                        itemCount: visible.length + 1,
                        itemBuilder: (_, index) {
                          if (index == 0) {
                            final selected = widget.current.isEmpty;
                            return ListTile(
                              dense: true,
                              leading: Icon(selected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked),
                              title: const Text('Any class'),
                              subtitle: Text('${names.length} classes total'),
                              onTap: () => Navigator.of(context).pop(''),
                            );
                          }
                          final name = visible[index - 1];
                          final selected = widget.current == name;
                          final count =
                              ClassRepository.getDescendants(name).length;
                          return ListTile(
                            dense: true,
                            leading: Icon(selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked),
                            title: Text(name),
                            subtitle:
                                Text(count == 1 ? '1 class' : '$count classes'),
                            onTap: () => Navigator.of(context).pop(name),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}
