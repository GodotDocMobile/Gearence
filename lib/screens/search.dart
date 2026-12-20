import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:godotclassreference/bloc/tap_event_arg.dart';
import 'package:godotclassreference/components/api_member_card.dart';
import 'package:godotclassreference/components/transient_scrollbar.dart';
import 'package:godotclassreference/isar/manager/class_repository.dart';
import 'package:godotclassreference/theme/themes.dart';

import 'class_detail.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController controller = TextEditingController();
  final ScrollController _resultsScrollController = ScrollController();
  Timer? _debounce;

  final _options = [
    'All',
    'Classes Only',
    'Methods Only',
    'Properties Only',
    'Signals Only',
    'Constants Only',
    'Enums Only',
    'Theme Items Only',
    'Annotations Only',
  ];
  String _searchCat = 'All';

  String _input = '';
  String _query = '';
  List<TapEventArg> _searchResults = [];

  List<PropertyType> _getActiveFilters() {
    if (_searchCat == 'All') return PropertyType.values;
    return switch (_searchCat) {
      'Classes Only' => [PropertyType.Class],
      'Methods Only' => [PropertyType.Method],
      'Properties Only' => [PropertyType.Property],
      'Signals Only' => [PropertyType.Signal],
      'Constants Only' => [PropertyType.Constant],
      'Enums Only' => [PropertyType.Enum],
      'Theme Items Only' => [PropertyType.ThemeItem],
      'Annotations Only' => [PropertyType.Annotation],
      _ => PropertyType.values,
    };
  }

  @override
  void initState() {
    super.initState();
    controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    final text = controller.text;
    _debounce?.cancel();

    if (text.trim().isEmpty) {
      if (!mounted) return;
      setState(() {
        _input = text;
        _query = '';
        _searchResults = [];
      });
      return;
    }

    setState(() {
      _input = text;
    });
    _debounce = Timer(const Duration(milliseconds: 140), () {
      _performSearch(text);
    });
  }

  void _performSearch(String text) {
    final query = text.trim();
    if (query.isEmpty) {
      if (!mounted) return;
      setState(() {
        _query = '';
        _searchResults = [];
      });
      return;
    }

    final activeFilters = _getActiveFilters();
    final results = ClassRepository.deepSearch(query, activeFilters);
    results.sort((a, b) => _compareResults(a, b, query));

    if (!mounted) return;
    setState(() {
      _query = query;
      _searchResults = results;
    });
  }

  int _compareResults(TapEventArg a, TapEventArg b, String term) {
    final aName = a.displayName ?? a.fieldName;
    final bName = b.displayName ?? b.fieldName;
    final aLower = aName.toLowerCase();
    final bLower = bName.toLowerCase();
    final query = term.toLowerCase();

    // 1. Exact match priority
    if (aLower == query && bLower != query) return -1;
    if (bLower == query && aLower != query) return 1;

    // 2. StartsWith priority (Prefix matching)
    final aStarts = aLower.startsWith(query);
    final bStarts = bLower.startsWith(query);
    if (aStarts && !bStarts) return -1;
    if (bStarts && !aStarts) return 1;

    // 3. Position of match (The earlier the match, the better)
    final aPos = aLower.indexOf(query);
    final bPos = bLower.indexOf(query);
    if (aPos != bPos) return aPos.compareTo(bPos);

    // 4. Length priority (Shorter strings are more likely what the user wants)
    if (aName.length != bName.length) {
      return aName.length.compareTo(bName.length);
    }

    // 5. Alphabetical fallback
    return aLower.compareTo(bLower);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    controller.removeListener(_onControllerChanged);
    controller.dispose();
    _resultsScrollController.dispose();
    super.dispose();
  }

  String _typeLabel(PropertyType? type) {
    return switch (type) {
      PropertyType.Class => 'Class',
      PropertyType.Method => 'Method',
      PropertyType.Signal => 'Signal',
      PropertyType.Enum => 'Enum',
      PropertyType.Property => 'Property',
      PropertyType.Constant => 'Constant',
      PropertyType.ThemeItem => 'Theme Property',
      PropertyType.Annotation => 'Annotation',
      _ => 'Item',
    };
  }

  (Color, Color) _typeColors(PropertyType? type, ColorScheme scheme) {
    switch (type) {
      case PropertyType.Class:
        return (scheme.primaryContainer, scheme.onPrimaryContainer);
      case PropertyType.Method:
        return (scheme.secondaryContainer, scheme.onSecondaryContainer);
      case PropertyType.Signal:
        return (scheme.tertiaryContainer, scheme.onTertiaryContainer);
      default:
        return (scheme.surfaceContainerHighest, scheme.onSurfaceVariant);
    }
  }

  IconData _typeIcon(PropertyType? type) {
    return switch (type) {
      PropertyType.Class => Icons.account_tree_outlined,
      PropertyType.Method => Icons.functions,
      PropertyType.Signal => Icons.sensors,
      PropertyType.Enum => Icons.list_alt,
      PropertyType.Property => Icons.tune,
      PropertyType.Constant => Icons.tag,
      PropertyType.ThemeItem => Icons.palette_outlined,
      PropertyType.Annotation => Icons.alternate_email,
      _ => Icons.article_outlined,
    };
  }

  List<InlineSpan> _highlightedName(
      String text, String query, TextStyle style, Color highlightColor) {
    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final index = lowerQuery.isEmpty ? -1 : lowerText.indexOf(lowerQuery);
    if (index < 0) {
      return [TextSpan(text: text, style: style)];
    }
    return [
      if (index > 0) TextSpan(text: text.substring(0, index), style: style),
      TextSpan(
        text: text.substring(index, index + query.length),
        style: style.copyWith(
          color: highlightColor,
          fontWeight: FontWeight.w800,
        ),
      ),
      if (index + query.length < text.length)
        TextSpan(text: text.substring(index + query.length), style: style),
    ];
  }

  Widget _buildSearchTile(BuildContext context, TapEventArg item) {
    final scheme = Theme.of(context).colorScheme;
    final displayName = item.displayName ?? item.fieldName;
    final isClass = item.propertyType == PropertyType.Class;
    final nameStyle = apiCodeStyle(
      context,
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: scheme.onSurface,
    );
    final colors = _typeColors(item.propertyType, scheme);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: colors.$1,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          _typeIcon(item.propertyType),
          size: 20,
          color: colors.$2,
        ),
      ),
      title: Text.rich(
        TextSpan(
          children: _highlightedName(
            displayName,
            _query,
            nameStyle,
            scheme.primary,
          ),
        ),
        textScaler: MediaQuery.textScalerOf(context),
      ),
      subtitle: isClass
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${_typeLabel(item.propertyType)} in ${item.className}',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ),
      trailing: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ClassDetail(
              className: item.className,
              args: item,
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, ColorScheme scheme) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search,
              size: 52,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 14),
            Text(
              'Search the Godot docs',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Find classes, methods, properties, signals, constants, enums, theme properties, and annotations.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResults(BuildContext context, ColorScheme scheme) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off,
              size: 52,
              color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 14),
            Text(
              'No results for "$_query"',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try a different spelling or change the search filter.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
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
          return Scaffold(
            appBar: AppBar(
              title: TextField(
                controller: controller,
                autofocus: true,
                style: TextStyle(color: scheme.onSurface),
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => FocusScope.of(context).unfocus(),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: 'Search docs',
                  hintStyle: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
              actions: [
                if (_input.isNotEmpty)
                  IconButton(
                    tooltip: 'Clear search term',
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      controller.clear();
                    },
                  ),
              ],
            ),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.filter_list,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            isExpanded: true,
                            value: _searchCat,
                            items: _options
                                .map((e) => DropdownMenuItem<String>(
                                      value: e,
                                      child: Text(e),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              setState(() {
                                _searchCat = v;
                              });
                              _debounce?.cancel();
                              _performSearch(controller.text);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_query.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${_searchResults.length} ${_searchResults.length == 1 ? 'result' : 'results'} for "$_query"',
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: _query.isEmpty
                      ? _buildEmptyState(context, scheme)
                      : _searchResults.isEmpty
                          ? _buildNoResults(context, scheme)
                          : TransientScrollbar(
                              controller: _resultsScrollController,
                              child: ListView.separated(
                                controller: _resultsScrollController,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                itemCount: _searchResults.length,
                                separatorBuilder: (_, __) => Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                  color: scheme.outlineVariant,
                                ),
                                itemBuilder: (context, index) =>
                                    _buildSearchTile(
                                        context, _searchResults[index]),
                              ),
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
