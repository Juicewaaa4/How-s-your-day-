import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/day_entry.dart';
import '../models/palette_model.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/color_picker_row.dart';
import '../widgets/emoji_picker_grid.dart';

class InputScreen extends StatefulWidget {
  const InputScreen({super.key});

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  int _selectedMoodIndex = -1;
  String? _selectedEmoji;
  bool _isSaving = false;

  Future<void> _save() async {
    if (_selectedMoodIndex < 0 || _selectedEmoji == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please pick a mood color and an activity! 😊',
            style: GoogleFonts.inter(color: Colors.white),
          ),
          backgroundColor: AppTheme.accent,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final entry = DayEntry(
      date: DateTime.now(),
      moodIndex: _selectedMoodIndex,
      emoji: _selectedEmoji!,
    );
    await StorageService.saveEntry(entry);

    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final palette = getPaletteById(StorageService.getActivePaletteId());
    final buttonColor = _selectedMoodIndex >= 0
        ? palette.colors[_selectedMoodIndex]
        : AppTheme.accent;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back button
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new,
                      color: AppTheme.textSecondary, size: 16),
                ),
              ),
              const SizedBox(height: 32),

              // Headline
              Text('How was your\nday?', style: AppTheme.heading1),
              const SizedBox(height: 8),
              Text(
                DateFormat('EEEE, MMMM d').format(DateTime.now()),
                style: AppTheme.body,
              ),
              const SizedBox(height: 40),

              // Mood section
              Text('MOOD', style: AppTheme.label),
              const SizedBox(height: 16),
              ColorPickerRow(
                selectedIndex: _selectedMoodIndex,
                onSelected: (i) =>
                    setState(() => _selectedMoodIndex = i),
              ),
              const SizedBox(height: 36),

              // Activity section
              Text('MAIN ACTIVITY', style: AppTheme.label),
              const SizedBox(height: 16),
              EmojiPickerGrid(
                selectedEmoji: _selectedEmoji,
                onSelected: (e) =>
                    setState(() => _selectedEmoji = e),
              ),
              const SizedBox(height: 40),

              // Save button
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: buttonColor.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: buttonColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          'Save Day ✨',
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
