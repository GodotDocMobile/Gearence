import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:godotclassreference/bloc/blocs.dart';
import 'package:godotclassreference/constants/keys.dart';

import 'package:godotclassreference/helpers/semantic_helpers.dart';
import 'package:godotclassreference/helpers/trim_translate.dart';
import 'package:godotclassreference/isar/manager/class_repository.dart';
import 'package:godotclassreference/screens/class_detail/class_annotations.dart';
import 'package:godotclassreference/theme/themes.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:godotclassreference/screens/class_detail/class_constants.dart';
import 'package:godotclassreference/screens/class_detail/class_enums.dart';
import 'package:godotclassreference/screens/class_detail/class_info.dart';
import 'package:godotclassreference/screens/class_detail/class_members.dart';
import 'package:godotclassreference/screens/class_detail/class_methods.dart';
import 'package:godotclassreference/screens/class_detail/class_signals.dart';
import 'package:godotclassreference/screens/class_detail/class_theme_items.dart';
import 'package:godotclassreference/components/node_tag.dart';
import 'package:godotclassreference/components/tab_count_pill.dart';

class ClassDetail extends StatefulWidget {
  final String className;
  final TapEventArg? args;

  const ClassDetail({Key? key, required this.className, this.args})
      : super(key: key);

  @override
  _ClassDetailState createState() => _ClassDetailState();
}

class _ClassDetailState extends State<ClassDetail>
    with SingleTickerProviderStateMixin {
  late TabController tabController; // No longer nullable
  late ClassContent classContent;
  late List<ClassTab> _tabs;
  late List<Widget> _tabViews;
  Map<String, String> _translationCache = {};
  bool _initialLinkHandled = false;
  Animation<double>? _routeAnimation;
  AnimationStatusListener? _routeStatusListener;

  @override
  void initState() {
    super.initState();

    // 1. Instant Memory Lookup (No Isar hit!)
    // If ClassDB is init in ClassList, this is O(1)
    classContent = ClassRepository.getClass(widget.className)!;

    // 2. Prepare tabs with empty labels initially so UI is non-blocking
    _tabs = getClassTabs(classContent, context, {});
    _tabViews = _tabs.map((t) => t.child!).toList();
    tabController = TabController(length: _tabs.length, vsync: this);

    // 3. Prepare translations in background
    _prepareUiLabels();

    // 4. Handle deep-links
    if (widget.args != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scheduleInitialLink(widget.args!);
      });
    }
  }

  /// Waits for the page-push transition to finish before animating to the
  /// target tab, otherwise the tab animation plays underneath the route
  /// transition and is never visible (e.g. links to another class's member).
  void _scheduleInitialLink(TapEventArg args) {
    if (!mounted) return;
    final animation = ModalRoute.of(context)?.animation;
    if (animation != null &&
        animation.status != AnimationStatus.completed &&
        animation.status != AnimationStatus.dismissed) {
      _routeAnimation = animation;
      _routeStatusListener = (status) {
        if (status == AnimationStatus.completed) {
          _detachRouteListener();
          if (mounted) _applyInitialLink(args);
        }
      };
      animation.addStatusListener(_routeStatusListener!);
    } else {
      _applyInitialLink(args);
    }
  }

  void _detachRouteListener() {
    if (_routeAnimation != null && _routeStatusListener != null) {
      _routeAnimation!.removeStatusListener(_routeStatusListener!);
    }
    _routeAnimation = null;
    _routeStatusListener = null;
  }

  TapEventArg _resolveTapEvent(TapEventArg args) {
    final resolvedType = ClassRepository.resolvePropertyType(
      args.className,
      args.propertyType,
      args.fieldName,
    );
    if (resolvedType == args.propertyType) return args;
    return TapEventArg(
      propertyType: resolvedType,
      className: args.className,
      fieldName: args.fieldName,
      displayName: args.displayName,
    );
  }

  bool _sameTapTarget(TapEventArg a, TapEventArg b) {
    return a.className == b.className &&
        a.fieldName == b.fieldName &&
        a.propertyType == b.propertyType;
  }

  void _applyInitialLink(TapEventArg rawArgs) {
    if (_initialLinkHandled || !mounted) return;
    _initialLinkHandled = true;
    final args = _resolveTapEvent(rawArgs);
    onLinkTap(args);
    if (mounted) blocs.tapEventBloc.add(args);
  }

  Future<void> _prepareUiLabels() async {
    // Avoid blocking the 'Slide' transition animation

    final labels = await Future.microtask(() => batchTranslate([
          UIInfoKeys.info,
          UIInfoKeys.enumerations,
          UIInfoKeys.constants,
          UIInfoKeys.properties,
          UIInfoKeys.methods,
          UIInfoKeys.signals,
          UIInfoKeys.themeProperties,
          UIInfoKeys.annotations,
        ]));

    if (mounted) {
      setState(() {
        _translationCache = labels;
        // Update tabs with real labels, but keep existing children
        _tabs = getClassTabs(classContent, context, _translationCache);
        _tabViews = _tabs.map((t) => t.child!).toList();
      });
    }
  }

  @override
  void dispose() {
    _detachRouteListener();
    tabController.dispose();
    super.dispose();
  }

  void onLinkTap(TapEventArg rawArgs) async {
    final args = _resolveTapEvent(rawArgs);
    if (args.className == widget.className) {
      int index = _tabs.indexWhere((w) => w.type == args.propertyType);
      if (index != -1 && index != tabController.index) {
        tabController.animateTo(index, duration: Duration(milliseconds: 100));
      }
      if (args.fieldName.isEmpty) {
        blocs.tapEventBloc.reached();
      }
    } else {
      Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ClassDetail(
              className: args.className,
              args: args,
            ),
          ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return BlocListener<TapEventBloc, TapEventArg>(
      bloc: blocs.tapEventBloc,
      listenWhen: (previous, current) =>
          current.className.isNotEmpty && ModalRoute.of(context)!.isCurrent,
      listener: (context, state) {
        onLinkTap(state);
        final resolved = _resolveTapEvent(state);
        if (state.className.isNotEmpty && !_sameTapTarget(state, resolved)) {
          blocs.tapEventBloc.add(resolved);
        }
      },
      child: Builder(builder: (context) {
        return MediaQuery(
          data: scaledMediaQueryData(context),
          child: Scaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  Flexible(
                    child: Semantics(
                      label: getSpacedClassName(widget.className),
                      child: ExcludeSemantics(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            widget.className,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (classContent.nodeType != classNodeType.None) ...[
                    const SizedBox(width: 8),
                    NodeTag(classContent: classContent),
                  ],
                ],
              ),
              bottom: TabBar(
                indicatorColor: scheme.primary,
                labelColor: scheme.primary,
                unselectedLabelColor: scheme.onSurfaceVariant,
                dividerColor: scheme.outlineVariant,
                indicatorSize: TabBarIndicatorSize.label,
                controller: tabController,
                isScrollable: true,
                tabs: _tabs.map((f) {
                  return Tab(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(f.title!),
                        if (f.showCnt) TabCountPill(count: f.itemCount ?? 0),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            body: TabBarView(
              controller: tabController,
              children: _tabViews,
            ),
          ),
        );
      }),
    );
  }
}

class ClassTab {
  ClassTab(this.type,
      {this.title,
      this.child,
      this.itemCount,
      this.eventStream,
      this.showCnt = false});

  final String? title;

  final PropertyType type;

  final Widget? child;

  final int? itemCount;

  final bool showCnt;

  final Stream<TapEventArg>? eventStream;
}

List<ClassTab> getClassTabs(ClassContent clsContent, BuildContext context,
    Map<String, String> _translationCache) {
  // Keep the core tabs (and their order) stable across all classes so inherited
  // navigation and zero-content parent links always have a destination.
  return <ClassTab>[
    ClassTab(
      PropertyType.Class,
      title: _translationCache[UIInfoKeys.info] ?? UIInfoKeys.info,
      child: ClassInfo(
        clsContent: clsContent,
      ),
    ),
    ClassTab(
      PropertyType.Property,
      title: _translationCache[UIInfoKeys.properties] ?? UIInfoKeys.properties,
      child: ClassMembers(
        clsContent: clsContent,
      ),
      showCnt: true,
      itemCount: clsContent.members.length,
    ),
    ClassTab(
      PropertyType.Method,
      title: _translationCache[UIInfoKeys.methods] ?? UIInfoKeys.methods,
      child: ClassMethods(
        clsContent: clsContent,
      ),
      showCnt: true,
      itemCount: clsContent.methods.length,
    ),
    ClassTab(
      PropertyType.Signal,
      title: _translationCache[UIInfoKeys.signals] ?? UIInfoKeys.signals,
      child: ClassSignals(
        clsContent: clsContent,
      ),
      showCnt: true,
      itemCount: clsContent.signals.length,
    ),
    ClassTab(
      PropertyType.Enum,
      title:
          _translationCache[UIInfoKeys.enumerations] ?? UIInfoKeys.enumerations,
      child: ClassEnums(
        clsContent: clsContent,
      ),
      showCnt: true,
      itemCount: clsContent.constants.where((w) => w.enumValue != null).length,
    ),
    ClassTab(
      PropertyType.Constant,
      title: _translationCache[UIInfoKeys.constants] ?? UIInfoKeys.constants,
      child: ClassConstants(
        clsContent: clsContent,
      ),
      showCnt: true,
      itemCount: clsContent.constants.where((w) => w.enumValue == null).length,
    ),
    ClassTab(
      PropertyType.ThemeItem,
      title: _translationCache[UIInfoKeys.themeProperties] ??
          UIInfoKeys.themeProperties,
      child: ClassThemeItems(
        clsContent: clsContent,
      ),
      showCnt: true,
      itemCount: clsContent.themeItems.length,
    ),
    ClassTab(
      PropertyType.Annotation,
      title:
          _translationCache[UIInfoKeys.annotations] ?? UIInfoKeys.annotations,
      child: ClassAnnotations(
        clsContent: clsContent,
      ),
      showCnt: true,
      itemCount: clsContent.annotations.length,
    ),
  ];
}
