import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:godotclassreference/bloc/blocs.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/helpers/trim_translate.dart';
import 'package:godotclassreference/isar/manager/settings_repository.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:godotclassreference/isar/schema/user_setting.dart';
import 'package:godotclassreference/theme/themes.dart';
import 'package:isar_plus/isar_plus.dart';

import 'class_detail.dart';

class SetFontSize extends StatefulWidget {
  const SetFontSize({Key? key}) : super(key: key);

  @override
  _SetFontSizeState createState() => _SetFontSizeState();
}

class _SetFontSizeState extends State<SetFontSize>
    with SingleTickerProviderStateMixin {
  late SettingsRepository settingsRepository;
  late UserSetting fontSizeRecord;
  late int dbFontSize;
  late int curFontSize;

  bool save = false;

  late ClassContent _previewClass;

  TabController? tabController;
  List<ClassTab> _tabs = [];

  Map<String, String> _translationCache = {};

  @override
  void initState() {
    super.initState();
    final Isar docIsar = GetIt.I(instanceName: MetadataKeys.docsIsarKey);
    settingsRepository = GetIt.I();
    fontSizeRecord = settingsRepository.getFontSize();
    curFontSize = fontSizeRecord.intValue!;
    dbFontSize = fontSizeRecord.intValue!;

    final node = docIsar.classContents.where().nameEqualTo('Node').findFirst()!;
    _previewClass = _buildPreviewClass(node);

    _translationCache = batchTranslate([
      UIInfoKeys.info,
      UIInfoKeys.enumerations,
      UIInfoKeys.constants,
      UIInfoKeys.properties,
      UIInfoKeys.methods,
      UIInfoKeys.signals,
      UIInfoKeys.themeProperties,
      UIInfoKeys.annotations,
    ]);

    _tabs = getClassTabs(_previewClass, context, _translationCache);
    tabController = TabController(
      vsync: this,
      length: _tabs.length,
    );
  }

  @override
  void dispose() {
    if (!save) {
      settingsRepository.saveSettings(fontSizeRecord..intValue = dbFontSize);
    }
    tabController?.dispose();
    super.dispose();
  }

  void _cancel() {
    settingsRepository.saveSettings(fontSizeRecord..intValue = dbFontSize);
    save = true;
    Navigator.of(context).pop();
  }

  void _save() {
    settingsRepository.saveSettings(fontSizeRecord..intValue = curFontSize);
    save = true;
    Navigator.of(context).pop();
  }

  Widget itemCountContainer(BuildContext context, int itemCount) {
    final scheme = Theme.of(context).colorScheme;
    final isEmpty = itemCount == 0;
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isEmpty
            ? scheme.surfaceContainerHighest
            : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        itemCount.toString(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color:
              isEmpty ? scheme.onSurfaceVariant : scheme.onSecondaryContainer,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return BlocListener<TapEventBloc, TapEventArg>(
      listenWhen: (previous, current) {
        return current.className.isNotEmpty;
      },
      bloc: blocs.tapEventBloc,
      listener: (context, state) {
        blocs.tapEventBloc.reached();
      },
      child: MediaQuery(
        data: scaledMediaQueryData(context),
        child: Builder(
          builder: (context) {
            return Scaffold(
              appBar: AppBar(
                title: const Text('Text size'),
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
                          if (f.showCnt)
                            itemCountContainer(context, f.itemCount ?? 0),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              bottomNavigationBar: Material(
                color: scheme.surfaceContainerLow,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Text('A'),
                            Expanded(
                              child: Slider(
                                value: curFontSize.toDouble(),
                                min: 0,
                                max: 4,
                                divisions: 4,
                                label: '${curFontSize + 1}',
                                semanticFormatterCallback: (value) =>
                                    'Text size ${value.toInt() + 1} of 5',
                                onChanged: (v) {
                                  setState(() {
                                    curFontSize = v.toInt();
                                    settingsRepository.saveSettings(
                                      fontSizeRecord..intValue = curFontSize,
                                    );
                                  });
                                },
                              ),
                            ),
                            const Text(
                              'A',
                              style: TextStyle(fontSize: 24),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _cancel,
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton(
                                onPressed: _save,
                                child: const Text('Save'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              body: TabBarView(
                controller: tabController,
                children: _tabs.map((c) {
                  return c.child!;
                }).toList(),
              ),
            );
          },
        ),
      ),
    );
  }
}

ClassContent _buildPreviewClass(ClassContent node) {
  return ClassContent(id: -1)
    ..name = 'DummyClass'
    ..inherits = 'ParentClass'
    ..inheritChain = '[Object] >> [Node] >> [CanvasItem]'
    ..briefDescription =
        'Properties of this class in the rest tabs are from Node.'
    ..version = 'x.x'
    ..description = '''
This is [b]bold Text.[/b]
This is [i]italic Text.[/i]
This is [code]inline code text.[/code]
This is [center]center text.[/center]
Next is two line break.[br]<- One[br]<- Two
This is [u]underline text.[/u]
This is [s] crossed text.[/s]
This is [url] url text.[/url]
This is [url=https://godotengine.org/] a link to official godot engine website.[/url] which is not implemented yet.
This is link to Node
This is link to [Node]
Next is color text

[color=aqua]aqua[/color]
[color=black]black[/color]
[color=blue]blue[/color]
[color=fuchsia]fuchsia[/color]
[color=gray]gray[/color]
[color=grey]grey[/color]
[color=green]green[/color]
[color=lime]lime[/color]
[color=maroon]maroon[/color]
[color=navy]navy[/color]
[color=olive]olive[/color]
[color=purple]purple[/color]
[color=red]red[/color]
[color=silver]silver[/color]
[color=teal]teal[/color]
[color=white]white[/color]
[color=yellow]yellow[/color]
[codeblock]
# code are from Button class
func _ready():
    var button = Button.new()
    button.text = "Click me"
    button.connect("pressed", self, "_button_pressed")
    add_child(button)

func _button_pressed():
    print("Hello world!")
[/codeblock]
'''
    ..constants = node.constants
    ..members = node.members
    ..methods = node.methods
    ..signals = node.signals
    ..themeItems = node.themeItems
    ..annotations = node.annotations;
}
