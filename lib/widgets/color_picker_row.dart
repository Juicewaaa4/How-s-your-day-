import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/palette_model.dart';
import '../services/storage_service.dart';

class ColorPickerRow extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const ColorPickerRow({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final palette = getPaletteById(StorageService.getActivePaletteId());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(palette.colors.length, (index) {
            final isSelected = selectedIndex == index;
            return GestureDetector(
              onTap: () => onSelected(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                width: isSelected ? 48 : 38,
                height: isSelected ? 48 : 38,
                decoration: BoxDecoration(
                  color: palette.colors[index],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color:
                        isSelected ? Colors.white : Colors.transparent,
                    width: 2.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color:
                                palette.colors[index].withOpacity(0.55),
                            blurRadius: 14,
                            spreadRadius: 2,
                          ),
                        ]
                      : null,
                ),
              ),
            );
          }),
        ),
        if (selectedIndex >= 0 && selectedIndex < palette.moodLabels.length)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  palette.moodLabels[selectedIndex],
                  key: ValueKey(selectedIndex),
                  style: GoogleFonts.inter(
                    color: palette.colors[selectedIndex],
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
