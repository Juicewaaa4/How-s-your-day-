import 'package:flutter/material.dart';

class PixelTile extends StatelessWidget {
  final Color? color;
  final String? emoji;
  final bool isToday;
  final bool isFuture;
  final bool isEmpty; // day exists but no entry
  final VoidCallback? onTap;

  const PixelTile({
    super.key,
    this.color,
    this.emoji,
    this.isToday = false,
    this.isFuture = false,
    this.isEmpty = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasEntry = color != null && emoji != null;

    Color bgColor;
    Color borderColor;
    double borderWidth;
    List<BoxShadow>? shadows;

    if (hasEntry) {
      bgColor = color!.withOpacity(0.82);
      borderColor = color!.withOpacity(0.35);
      borderWidth = 1.0;
      shadows = [
        BoxShadow(color: color!.withOpacity(0.25), blurRadius: 6),
      ];
    } else if (isFuture) {
      bgColor = const Color(0xFF111111);
      borderColor = const Color(0xFF1C1C1C);
      borderWidth = 1.0;
    } else if (isToday) {
      bgColor = const Color(0xFF1E1E1E);
      borderColor = const Color(0xFF7B61FF);
      borderWidth = 2.0;
      shadows = [
        const BoxShadow(
          color: Color(0x407B61FF),
          blurRadius: 8,
          spreadRadius: 1,
        ),
      ];
    } else {
      bgColor = const Color(0xFF1A1A1A);
      borderColor = const Color(0xFF262626);
      borderWidth = 1.0;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: borderColor, width: borderWidth),
          boxShadow: shadows,
        ),
        child: hasEntry
            ? Center(
                child: Text(
                  emoji!,
                  style: const TextStyle(fontSize: 11),
                  textAlign: TextAlign.center,
                ),
              )
            : isToday
                ? Center(
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        color: Color(0xFF7B61FF),
                        shape: BoxShape.circle,
                      ),
                    ),
                  )
                : null,
      ),
    );
  }
}
