import 'package:godotclassreference/bloc/tap_event_arg.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:isar_plus/isar_plus.dart';

class _SearchEntry {
  final String fieldName;
  final String? displayName;
  final String lowerFieldName;
  final String className;
  final PropertyType propertyType;

  const _SearchEntry({
    required this.fieldName,
    required this.lowerFieldName,
    required this.className,
    required this.propertyType,
    this.displayName,
  });
}

class ClassRepository {
  // Ordered list for the class list, plus a map for O(1) lookups.
  static final List<ClassContent> _classList = [];
  static final Map<String, ClassContent> _cache = {};

  // Ancestor class name -> descendants (including the ancestor itself), sorted.
  static final Map<String, List<ClassContent>> _descendantsByAncestor = {};

  // Precomputed lowercase search index; rebuilt when classes are loaded.
  static final List<_SearchEntry> _searchEntries = [];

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
    _buildSearchIndex();
    _isInitialized = true;
  }

  /// Prepares the repository for a version switch or re-initialization.
  /// Clears in-memory lists and cache to free up memory.
  static void clear() {
    _classList.clear();
    _cache.clear();
    _descendantsByAncestor.clear();
    _searchEntries.clear();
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

  static void _buildSearchIndex() {
    _searchEntries.clear();
    for (final cls in _classList) {
      final className = cls.name;
      if (className == null || className.isEmpty) continue;
      _searchEntries.add(_SearchEntry(
        fieldName: className,
        lowerFieldName: className.toLowerCase(),
        className: className,
        propertyType: PropertyType.Class,
      ));

      void addField(String? name, PropertyType type,
          {String? fieldName, String? displayName}) {
        if (name == null || name.isEmpty) return;
        final fName = fieldName ?? name;
        _searchEntries.add(_SearchEntry(
          fieldName: fName,
          displayName: displayName,
          lowerFieldName: name.toLowerCase(),
          className: className,
          propertyType: type,
        ));
      }

      for (final m in cls.methods) {
        addField(m.name, PropertyType.Method);
      }
      for (final s in cls.signals) {
        addField(s.name, PropertyType.Signal);
      }
      for (final p in cls.members) {
        addField(p.name, PropertyType.Property);
      }
      for (final t in cls.themeItems) {
        addField(t.name, PropertyType.ThemeItem);
      }
      for (final a in cls.annotations) {
        addField(a.name, PropertyType.Annotation);
      }

      final enumFirstConstant = <String, String>{};
      for (final c in cls.constants) {
        final name = c.name;
        if (name == null || name.isEmpty) continue;
        final enumName = c.enumValue;
        if (enumName != null && enumName.isNotEmpty) {
          enumFirstConstant.putIfAbsent(enumName, () => name);
          addField(
            name,
            PropertyType.Enum,
            fieldName: '$enumName.$name',
            displayName: name,
          );
        } else {
          addField(name, PropertyType.Constant);
        }
      }
      for (final entry in enumFirstConstant.entries) {
        _searchEntries.add(_SearchEntry(
          fieldName: '${entry.key}:.${entry.value}',
          displayName: entry.key,
          lowerFieldName: entry.key.toLowerCase(),
          className: className,
          propertyType: PropertyType.Enum,
        ));
      }
    }
  }

  /// O(1) lookup for ClassDetail and Links
  static ClassContent? getClass(String name) => _cache[name];

  static bool _ownsConstantOrEnum(ClassContent cls, String fieldName) {
    return cls.constants.any((c) => c.name == fieldName) ||
        cls.constants.any((c) => c.enumValue == fieldName);
  }

  static bool _isEnumTarget(ClassContent cls, String fieldName) {
    final matching = cls.constants.where((c) => c.name == fieldName);
    if (matching.isNotEmpty) {
      return matching.any((c) => (c.enumValue ?? '').isNotEmpty);
    }
    return cls.constants.any((c) => c.enumValue == fieldName);
  }

  /// Resolves constant/enum doc links to the class and tab that own the target.
  ///
  /// Godot's BBCode tags enum values as `[constant NAME]` and omits the class
  /// qualifier for global-scope constants (e.g. `PROPERTY_HINT_GLOBAL_FILE`
  /// referenced from `@GDScript`). Returns the original event if nothing better
  /// can be determined.
  static TapEventArg resolveTapTarget(TapEventArg args) {
    if (args.fieldName.isEmpty ||
        (args.propertyType != PropertyType.Constant &&
            args.propertyType != PropertyType.Enum)) {
      return args;
    }

    ClassContent? owner;
    final current = args.className.isEmpty ? null : getClass(args.className);
    if (current != null && _ownsConstantOrEnum(current, args.fieldName)) {
      owner = current;
    } else {
      final globalScope = getClass('@GlobalScope');
      if (globalScope != null &&
          _ownsConstantOrEnum(globalScope, args.fieldName)) {
        owner = globalScope;
      } else {
        final matches = _classList
            .where((cls) => _ownsConstantOrEnum(cls, args.fieldName))
            .toList();
        if (matches.length == 1) owner = matches.first;
      }
    }

    if (owner == null || owner.name == null) return args;
    final isEnum = _isEnumTarget(owner, args.fieldName);
    final resolvedType = isEnum ? PropertyType.Enum : PropertyType.Constant;
    if (owner.name == args.className && resolvedType == args.propertyType) {
      return args;
    }
    return TapEventArg(
      propertyType: resolvedType,
      className: owner.name!,
      fieldName: args.fieldName,
      displayName: args.displayName,
    );
  }

  /// Resolves ambiguous doc links (e.g. `[constant SOME_ENUM_VALUE]`) to the
  /// tab that actually owns the member. Godot's BBCode marks enum values as
  /// `constant`, while they are stored together with enum metadata in the
  /// class constants list.
  static PropertyType? resolvePropertyType(
    String? className,
    PropertyType? propertyType,
    String fieldName,
  ) {
    if (propertyType != PropertyType.Constant &&
        propertyType != PropertyType.Enum) {
      return propertyType;
    }
    final cls = className == null ? null : getClass(className);
    if (cls == null) return propertyType;

    final matchingConstants =
        cls.constants.where((c) => c.name == fieldName).toList();
    if (matchingConstants.isNotEmpty) {
      final isEnumMember =
          matchingConstants.any((c) => (c.enumValue ?? '').isNotEmpty);
      return isEnumMember ? PropertyType.Enum : PropertyType.Constant;
    }

    if (propertyType == PropertyType.Enum) {
      final isEnumGroup = cls.constants.any((c) => c.enumValue == fieldName);
      if (isEnumGroup) return PropertyType.Enum;
    }
    return propertyType;
  }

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

  static List<TapEventArg> deepSearch(
      String query, List<PropertyType> activeFilters) {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return [];
    final allowed = activeFilters.toSet();
    final List<TapEventArg> results = [];

    for (final entry in _searchEntries) {
      if (!allowed.contains(entry.propertyType)) continue;
      if (entry.lowerFieldName.contains(term)) {
        results.add(TapEventArg(
          propertyType: entry.propertyType,
          className: entry.className,
          fieldName: entry.fieldName,
          displayName: entry.displayName ?? entry.fieldName,
        ));
      }
    }
    return results;
  }
}
