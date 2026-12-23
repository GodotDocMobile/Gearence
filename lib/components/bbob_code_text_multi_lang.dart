import 'package:bbob_dart/bbob_dart.dart' as bbob;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_highlight/themes/arduino-light.dart';
import 'package:flutter_highlight/themes/atom-one-dark.dart';
import 'package:godotclassreference/theme/themes.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/theme/app_settings_scope.dart';

class BBOBCodeTextMultiLang extends StatefulWidget {
  final bbob.Element bbobElement;
  const BBOBCodeTextMultiLang({Key? key, required this.bbobElement})
      : super(key: key);

  @override
  State<BBOBCodeTextMultiLang> createState() => _BBOBCodeTextMultiLangState();
}

class _BBOBCodeTextMultiLangState extends State<BBOBCodeTextMultiLang> {
  int tabIndex = 0;
  String gdScriptCodeText = '';
  String cSharpScriptCOdeText = '';
  bool _hasGdScript = false;
  bool _hasCSharp = false;
  bool _initialTabChosen = false;

  @override
  void initState() {
    for (var c in widget.bbobElement.children) {
      if (c.runtimeType == bbob.Element) {
        var e = c as bbob.Element;
        if (e.tag == 'gdscript') {
          gdScriptCodeText = e.textContent;
          _hasGdScript = true;
        } else {
          cSharpScriptCOdeText = e.textContent;
          _hasCSharp = true;
        }
      }
    }
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialTabChosen) return;
    _initialTabChosen = true;
    final preferredLanguage =
        AppSettingsScope.maybeOf(context)?.defaultCodeLanguage ??
            CodeLanguages.gdscript;
    if (_hasGdScript && _hasCSharp) {
      tabIndex = preferredLanguage == CodeLanguages.csharp ? 1 : 0;
    } else if (!_hasGdScript && _hasCSharp) {
      tabIndex = 1;
    } else {
      tabIndex = 0;
    }
  }

  Widget codeDisplayWidget(bool isDark) {
    switch (tabIndex) {
      case 0:
        return ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(dragDevices: {
              PointerDeviceKind.mouse,
              PointerDeviceKind.touch,
            }),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: HighlightView(
                gdScriptCodeText,
                language: 'gdscript',
                textStyle: scaledCodeBlockTextStyle(context),
                theme: isDark ? atomOneDarkTheme : arduinoLightTheme,
                padding: EdgeInsets.all(10),
              ),
            ));
      case 1:
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(dragDevices: {
            PointerDeviceKind.mouse,
            PointerDeviceKind.touch,
          }),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: HighlightView(
              cSharpScriptCOdeText,
              language: 'csharp',
              textStyle: scaledCodeBlockTextStyle(context),
              theme: isDark ? atomOneDarkTheme : arduinoLightTheme,
              padding: EdgeInsets.all(10),
            ),
          ),
        );
      default:
        return Container();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DefaultTabController(
      length: 2,
      initialIndex: tabIndex,
      child: Container(
        margin: EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey, width: 3),
          borderRadius: BorderRadius.circular(5.0),
        ),
        child: Column(children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TabBar(
              indicatorSize: TabBarIndicatorSize.label,
              tabs: [
                Tab(
                  child: Container(
                    padding: EdgeInsets.all(10),
                    child: Text(
                      "GDScript",
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black),
                    ),
                  ),
                ),
                Tab(
                  child: Container(
                    padding: EdgeInsets.all(10),
                    child: Text(
                      "C#",
                      style: TextStyle(
                          color: isDark ? Colors.white : Colors.black),
                    ),
                  ),
                ),
              ],
              onTap: (value) {
                setState(() {
                  tabIndex = value;
                });
              },
            ),
          ),
          codeDisplayWidget(isDark),
        ]),
      ),
    );
  }
}
