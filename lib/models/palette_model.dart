import 'package:flutter/material.dart';

class PaletteModel {
  final String id;
  final String name;
  final String description;
  final String emoji;
  final List<Color> colors; // 6 colors, index 0..5 maps to moodIndex
  final List<String> moodLabels;

  const PaletteModel({
    required this.id,
    required this.name,
    required this.description,
    required this.emoji,
    required this.colors,
    required this.moodLabels,
  });

  Color colorForMood(int moodIndex) {
    return colors[moodIndex.clamp(0, colors.length - 1)];
  }
}

const List<PaletteModel> availablePalettes = [
  PaletteModel(
    id: 'default',
    name: 'Default',
    description: 'Clean, vibrant moods for everyday use.',
    emoji: '🎨',
    colors: [
      Color(0xFF4CAF50), // 0 - Great
      Color(0xFF2196F3), // 1 - Calm
      Color(0xFFFFEB3B), // 2 - Okay
      Color(0xFFFF9800), // 3 - Meh
      Color(0xFFE91E63), // 4 - Stressful
      Color(0xFF9C27B0), // 5 - Creative
    ],
    moodLabels: ['Great', 'Calm', 'Okay', 'Meh', 'Stressful', 'Creative'],
  ),
  PaletteModel(
    id: 'matcha_lofi',
    name: 'Matcha Lofi',
    description: 'Soft pastels for a cozy, earthy vibe.',
    emoji: '🍵',
    colors: [
      Color(0xFF8FBC8F), // 0 - Peaceful
      Color(0xFF7CB99A), // 1 - Fresh
      Color(0xFFD4C5A9), // 2 - Mellow
      Color(0xFFAFB42B), // 3 - Grounded
      Color(0xFF8D6E63), // 4 - Tired
      Color(0xFFA5B99A), // 5 - Warm
    ],
    moodLabels: ['Peaceful', 'Fresh', 'Mellow', 'Grounded', 'Tired', 'Warm'],
  ),
  PaletteModel(
    id: 'sunset',
    name: 'Sunset',
    description: 'Warm, golden tones of the golden hour.',
    emoji: '🌅',
    colors: [
      Color(0xFFFF7043), // 0 - Energetic
      Color(0xFFFFB300), // 1 - Golden
      Color(0xFFEF5350), // 2 - Passionate
      Color(0xFFFF8A65), // 3 - Warm
      Color(0xFFBF360C), // 4 - Intense
      Color(0xFFFFCDD2), // 5 - Dreamy
    ],
    moodLabels: ['Energetic', 'Golden', 'Passionate', 'Warm', 'Intense', 'Dreamy'],
  ),
  PaletteModel(
    id: 'midnight',
    name: 'Midnight',
    description: 'Deep blues and purples for introspective days.',
    emoji: '🌙',
    colors: [
      Color(0xFF5C6BC0), // 0 - Focused
      Color(0xFF7986CB), // 1 - Serene
      Color(0xFF42A5F5), // 2 - Hopeful
      Color(0xFF26C6DA), // 3 - Refreshed
      Color(0xFF7E57C2), // 4 - Pensive
      Color(0xFF26A69A), // 5 - Balanced
    ],
    moodLabels: ['Focused', 'Serene', 'Hopeful', 'Refreshed', 'Pensive', 'Balanced'],
  ),
];

PaletteModel getPaletteById(String id) {
  return availablePalettes.firstWhere(
    (p) => p.id == id,
    orElse: () => availablePalettes.first,
  );
}
