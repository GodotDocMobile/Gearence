import 'package:flutter_test/flutter_test.dart';
import 'package:godotclassreference/helpers/language_names.dart';
import 'package:godotclassreference/helpers/semantic_helpers.dart';

void main() {
  test('translationDisplayName maps Godot locale codes', () {
    expect(translationDisplayName('en'), 'English');
    expect(translationDisplayName('de'), 'German');
    expect(translationDisplayName('pt_BR'), 'Portuguese (Brazil)');
    expect(translationDisplayName('zh_Hans'), 'Chinese (Simplified)');
    expect(translationDisplayName('unknown_code'), 'unknown_code');
  });

  test('getSpacedClassName splits CamelCase names', () {
    expect(getSpacedClassName('Node'), ' Node');
    expect(getSpacedClassName('Node2D'), ' Node2 D');
  });
}
