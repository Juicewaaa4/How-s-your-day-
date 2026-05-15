import 'package:flutter/material.dart';

const List<String> kEmojiSet = [
  '💻', '📚', '🎮', '🏋️', '🍕', '☕',
  '🎵', '🎨', '🛌', '✈️', '🌿', '🧘',
  '🫂', '🎉', '💼', '🏃', '🍜', '🌙',
  '📖', '🌅', '🐶', '🎬', '🛒', '🧹',
];

class EmojiPickerGrid extends StatelessWidget {
  final String? selectedEmoji;
  final ValueChanged<String> onSelected;

  const EmojiPickerGrid({
    super.key,
    this.selectedEmoji,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 6,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemCount: kEmojiSet.length,
      itemBuilder: (context, index) {
        final emoji = kEmojiSet[index];
        final isSelected = selectedEmoji == emoji;

        return GestureDetector(
          onTap: () => onSelected(emoji),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF7B61FF).withOpacity(0.22)
                  : const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF7B61FF)
                    : const Color(0xFF2A2A2A),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Text(
                emoji,
                style: TextStyle(fontSize: isSelected ? 22 : 18),
              ),
            ),
          ),
        );
      },
    );
  }
}
