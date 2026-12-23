import 'package:bbob_dart/bbob_dart.dart' as bbob;
import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godotclassreference/components/bbob_code_text_multi_lang.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/theme/app_settings_scope.dart';
import 'package:godotclassreference/theme/themes.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  bbob.Element parseCodeBlocks(String content) {
    final parsed = bbob.parse(
      '[codeblocks][gdscript]$content[/gdscript][csharp]'
      'GD.Print("$content");[/csharp][/codeblocks]',
      openTag: '[',
      closeTag: ']',
    );
    return parsed
        .whereType<bbob.Element>()
        .firstWhere((e) => e.tag == 'codeblocks');
  }

  Widget buildSubject(String defaultLanguage) {
    return AppSettingsScope(
      fontSize: 0,
      monospace: false,
      version: '4.8',
      translation: 'en',
      defaultCodeLanguage: defaultLanguage,
      child: MaterialApp(
        theme: lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: BBOBCodeTextMultiLang(
              bbobElement: parseCodeBlocks('print("hi")'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'BBOBCodeTextMultiLang starts on C# when default language is C#',
    (tester) async {
      await tester.pumpWidget(buildSubject(CodeLanguages.csharp));
      await tester.pumpAndSettle();

      final highlight = tester.widget<HighlightView>(
        find.byType(HighlightView),
      );
      expect(highlight.language, 'csharp');

      final tabController = DefaultTabController.of(
        tester.element(find.byType(TabBar)),
      );
      expect(tabController.index, 1);
    },
  );

  testWidgets(
    'BBOBCodeTextMultiLang starts on GDScript by default',
    (tester) async {
      await tester.pumpWidget(buildSubject(CodeLanguages.gdscript));
      await tester.pumpAndSettle();

      final highlight = tester.widget<HighlightView>(
        find.byType(HighlightView),
      );
      expect(highlight.language, 'gdscript');

      final tabController = DefaultTabController.of(
        tester.element(find.byType(TabBar)),
      );
      expect(tabController.index, 0);
    },
  );
}
