import 'package:godotclassreference/bloc/tap_event_arg.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:isar_plus/isar_plus.dart';

class ClassRepository {
  // 1. Changed to a List for faster ordered iteration (like the Class List)
  static final List<ClassContent> _classList = [];
  // 2. Kept the Map for O(1) lookups (like Links/Detail pages)
  static final Map<String, ClassContent> _cache = {};

  // Ancestor class name -> descendants (including the ancestor itself), sorted.
  static final Map<String, List<ClassContent>> _descendantsByAncestor = {};

  static bool _isInitialized = false;
  static bool get isInitialized => _isInitialized;

  static Future<void> init(Isar isar) async {
    if (_isInitialized) return;

    // Use findAllAsync to prevent blocking the splash/init screen
    final data = await isar.classContents.where().sortByName().findAllAsync();

    for (var c in data) {
      _classList.add(c);
      _cache[c.name!] = c;
    }
    _buildDescendantIndex();
    _isInitialized = true;
  }

  /// Prepares the repository for a version switch or re-initialization.
  /// Clears in-memory lists and cache to free up memory.
  static void clear() {
    _classList.clear();
    _cache.clear();
    _descendantsByAncestor.clear();
    _isInitialized = false;
  }

  static void _buildDescendantIndex() {
    _descendantsByAncestor.clear();
    final ancestorRegex = RegExp(r'\[([^\]]+)\]');
    for (final c in _classList) {
      final ancestors = <String>{};
      final name = c.name;
      if (name != null && name.isNotEmpty) ancestors.add(name);

      final chain = c.inheritChain;
      if (chain != null && chain.trim().isNotEmpty) {
        for (final match in ancestorRegex.allMatches(chain)) {
          final ancestor = match.group(1)?.trim();
          if (ancestor != null && ancestor.isNotEmpty) ancestors.add(ancestor);
        }
      }

      final parent = c.inherits;
      if (parent != null && parent.trim().isNotEmpty)
        ancestors.add(parent.trim());

      for (final ancestor in ancestors) {
        _descendantsByAncestor.putIfAbsent(ancestor, () => []).add(c);
      }
    }
  }

  /// O(1) lookup for ClassDetail and Links
  static ClassContent? getClass(String name) => _cache[name];

  /// The full, sorted list for the main UI
  static List<ClassContent> getClassList() => _classList;

  /// All descendants of [className], including [className] itself.
  static List<ClassContent> getDescendants(String className) {
    return _descendantsByAncestor[className.trim()] ?? const <ClassContent>[];
  }

  /// Count of classes of [type], optionally limited to descendants of [parent].
  static int countForType(classNodeType type, {String? parent}) {
    final source = (parent != null && parent.trim().isNotEmpty)
        ? getDescendants(parent)
        : _classList;
    return source.where((c) => c.nodeType == type).length;
  }

  /// High-speed in-memory filtering for the ClassList toggle switches.
  ///
  /// Category toggles are OR-ed together; an optional [parent] filter is
  /// AND-ed with the category result and includes the parent itself.
  static List<ClassContent> getFiltered(List<int> enabledTypeIndices,
      {String? parent}) {
    final mask = enabledTypeIndices.fold<int>(0, (m, i) {
      if (i < 0 || i >= 32) return m;
      return m | (1 << i);
    });

    final source = (parent != null && parent.trim().isNotEmpty)
        ? getDescendants(parent)
        : _classList;

    return source
        .where((c) => (mask & (1 << c.nodeType.index)) != 0)
        .toList(growable: false);
  }

  static bool class_exists(String name) => _cache.containsKey(name);

  static List<TapEventArg> deepSearch(
      String query, List<PropertyType> activeFilters) {
    if (query.isEmpty) return [];

    final term = query.toLowerCase();
    final List<TapEventArg> results = [];

    for (var cls in _classList) {
      final className = cls.name!;
      final classNameLower = className.toLowerCase();

      // 1. Search Class Name
      if (activeFilters.contains(PropertyType.Class) &&
          classNameLower.contains(term)) {
        results.add(TapEventArg(
            fieldName: className,
            propertyType: PropertyType.Class,
            className: className));
      }

      // 2. Search Methods
      if (activeFilters.contains(PropertyType.Method)) {
        for (var m in cls.methods) {
          if (m.name!.toLowerCase().contains(term)) {
            results.add(TapEventArg(
                fieldName: m.name!,
                propertyType: PropertyType.Method,
                className: className));
          }
        }
      }

      // 3. Search Signals
      if (activeFilters.contains(PropertyType.Signal)) {
        for (var s in cls.signals) {
          if (s.name!.toLowerCase().contains(term)) {
            results.add(TapEventArg(
                fieldName: s.name!,
                propertyType: PropertyType.Signal,
                className: className));
          }
        }
      }

      // 4. Search Constants & Enums
      if (cls.constants.isNotEmpty) {
        final searchConstants = activeFilters.contains(PropertyType.Constant);
        final searchEnums = activeFilters.contains(PropertyType.Enum);

        if (searchConstants || searchEnums) {
          // Track unique enum names seen in this class to avoid duplicates
          final seenEnums = <String>{};

          for (var c in cls.constants) {
            final cNameLower = c.name!.toLowerCase();
            final enumName = c.enumValue;

            // Case A: Search Enum Names (Like 'Mode' in 'ProcessMode')
            if (searchEnums && enumName != null) {
              final enumLower = enumName.toLowerCase();
              if (enumLower.contains(term) && !seenEnums.contains(enumName)) {
                seenEnums.add(enumName);
                results.add(TapEventArg(
                    propertyType: PropertyType.Enum,
                    className: className,
                    // Using your specific navigation format: "EnumName:.FirstValue"
                    fieldName: "$enumName:.${c.name}"));
              }

              // Case B: Search Enum Values (The specific constants inside the enum)
              if (cNameLower.contains(term)) {
                results.add(TapEventArg(
                    propertyType: PropertyType.Enum,
                    className: className,
                    fieldName: "$enumName.${c.name}"));
              }
            }
            // Case C: Search standalone Constants
            else if (searchConstants && cNameLower.contains(term)) {
              results.add(TapEventArg(
                  fieldName: c.name!,
                  propertyType: PropertyType.Constant,
                  className: className));
            }
          }
        }
      }

      // 5. Search Properties (Members)
      if (activeFilters.contains(PropertyType.Property)) {
        for (var p in cls.members) {
          if (p.name!.toLowerCase().contains(term)) {
            results.add(TapEventArg(
                fieldName: p.name!,
                propertyType: PropertyType.Property,
                className: className));
          }
        }
      }

      // 6. Search Theme Items
      if (activeFilters.contains(PropertyType.ThemeItem)) {
        for (var t in cls.themeItems) {
          if (t.name!.toLowerCase().contains(term)) {
            results.add(TapEventArg(
                fieldName: t.name!,
                propertyType: PropertyType.ThemeItem,
                className: className));
          }
        }
      }
    }

    return results;
  }
}
