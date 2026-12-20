import 'package:flutter/material.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';

/*
Godot blue brand seed: #478CBF
Supporting accents: #7A6BB5 (violet), #C9852B (amber), #2E8B57 (green)
*/

final Map<int, Color> godotThemeColorMap = {
  50: Color(0xFFE3F2FB),
  100: Color(0xFFC7E4F7),
  200: Color(0xFFA4D2F0),
  300: Color(0xFF7FB6E3),
  400: Color(0xFF5EA2D4),
  500: Color(0xFF478CBF),
  600: Color(0xFF3B79A8),
  700: Color(0xFF2F658F),
  800: Color(0xFF245075),
  900: Color(0xFF193A57),
};

final Color godotColor = MaterialColor(0xFF478CBF, godotThemeColorMap);

Color hexToColor(String hexString, {String alphaChannel = 'FF'}) {
  return Color(int.parse(hexString.replaceFirst('#', '0x$alphaChannel')));
}

// Accessible semantic colors for light mode.
final Color enumColor = Color(0xFF2B8DA3);
final Color functionColor = Color(0xFF2E6FD0);
final Color builtinValueColor = Color(0xFFC94A5A);
final Color classColor = Color(0xFF2E8B57);
final Color signalColor = Color(0xFFB87A16);

// Lighter semantic variants for dark backgrounds.
final Color enumColorDark = Color(0xFF6CC7DD);
final Color functionColorDark = Color(0xFF7FB0FF);
final Color builtinValueColorDark = Color(0xFFFF8B99);
final Color classColorDark = Color(0xFF7BD6A0);
final Color signalColorDark = Color(0xFFE8B85C);

// Node tag colors for light mode.
final Map<classNodeType, Color> tagColor = {
  classNodeType.D2: Color(0xFFBFD4F5),
  classNodeType.D3: Color(0xFFF4B8B8),
  classNodeType.Control: Color(0xFFB5E6C2),
  classNodeType.VisualScript: Color(0xFFCBD5E1),
  classNodeType.VisualShader: Color(0xFFCBD5E1),
  classNodeType.Other: Color(0xFFCBD5E1),
  classNodeType.None: Color(0xFFCBD5E1),
};

// Node tag text colors for light mode.
final Map<classNodeType, Color> tagTextColor = {
  classNodeType.D2: Color(0xFF183A66),
  classNodeType.D3: Color(0xFF5A1E1E),
  classNodeType.Control: Color(0xFF1C4A2C),
  classNodeType.VisualScript: Color(0xFF25313F),
  classNodeType.VisualShader: Color(0xFF25313F),
  classNodeType.Other: Color(0xFF25313F),
  classNodeType.None: Color(0xFF25313F),
};

// Node tag colors for dark mode.
final Map<classNodeType, Color> tagColorDark = {
  classNodeType.D2: Color(0xFF2D4A6E),
  classNodeType.D3: Color(0xFF6E3333),
  classNodeType.Control: Color(0xFF2F5A3E),
  classNodeType.VisualScript: Color(0xFF3B4A5A),
  classNodeType.VisualShader: Color(0xFF3B4A5A),
  classNodeType.Other: Color(0xFF3B4A5A),
  classNodeType.None: Color(0xFF3B4A5A),
};

// Node tag text colors for dark mode.
final Map<classNodeType, Color> tagTextColorDark = {
  classNodeType.D2: Color(0xFFD7E6FA),
  classNodeType.D3: Color(0xFFF8D4D4),
  classNodeType.Control: Color(0xFFD4F2DD),
  classNodeType.VisualScript: Color(0xFFDCE6F0),
  classNodeType.VisualShader: Color(0xFFDCE6F0),
  classNodeType.Other: Color(0xFFDCE6F0),
  classNodeType.None: Color(0xFFDCE6F0),
};
