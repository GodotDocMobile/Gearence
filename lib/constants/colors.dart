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
  classNodeType.D2: const Color(0xFFD6E8FA),
  classNodeType.D3: const Color(0xFFFAD9D9),
  classNodeType.Control: const Color(0xFFD7F0E0),
  classNodeType.VisualScript: const Color(0xFFE9E2F8),
  classNodeType.VisualShader: const Color(0xFFF8E9D2),
  classNodeType.Other: const Color(0xFFE4EAF0),
  classNodeType.None: const Color(0xFFE4EAF0),
};

// Node tag text colors for light mode.
final Map<classNodeType, Color> tagTextColor = {
  classNodeType.D2: const Color(0xFF124B77),
  classNodeType.D3: const Color(0xFF7A2626),
  classNodeType.Control: const Color(0xFF175A36),
  classNodeType.VisualScript: const Color(0xFF4D357C),
  classNodeType.VisualShader: const Color(0xFF6B4715),
  classNodeType.Other: const Color(0xFF3A4A5A),
  classNodeType.None: const Color(0xFF3A4A5A),
};

// Node tag colors for dark mode.
final Map<classNodeType, Color> tagColorDark = {
  classNodeType.D2: const Color(0xFF234560),
  classNodeType.D3: const Color(0xFF5C2A2A),
  classNodeType.Control: const Color(0xFF244C37),
  classNodeType.VisualScript: const Color(0xFF3E3058),
  classNodeType.VisualShader: const Color(0xFF57401F),
  classNodeType.Other: const Color(0xFF2E3A46),
  classNodeType.None: const Color(0xFF2E3A46),
};

// Node tag text colors for dark mode.
final Map<classNodeType, Color> tagTextColorDark = {
  classNodeType.D2: const Color(0xFFD4E9FC),
  classNodeType.D3: const Color(0xFFFADADA),
  classNodeType.Control: const Color(0xFFD6F1E0),
  classNodeType.VisualScript: const Color(0xFFEAE3FA),
  classNodeType.VisualShader: const Color(0xFFFAEAD4),
  classNodeType.Other: const Color(0xFFDEE7F0),
  classNodeType.None: const Color(0xFFDEE7F0),
};
