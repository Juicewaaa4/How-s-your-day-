import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/palette_model.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late String _activePaletteId;

  @override
  void initState() {
    super.initState();
    _activePaletteId = StorageService.getActivePaletteId();
  }

  Future<void> _selectPalette(String id) async {
    await StorageService.saveActivePaletteId(id);
    setState(() => _activePaletteId = id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: Text('Palettes',
            style: GoogleFonts.spaceGrotesk(
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: AppTheme.textSecondary, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        children: [
          Text('Choose your color palette',
              style: AppTheme.body.copyWith(
                  fontSize: 13, color: AppTheme.textSecondary)),
          const SizedBox(height: 20),
          ...availablePalettes.map((palette) {
            final isActive = palette.id == _activePaletteId;
            return GestureDetector(
              onTap: () => _selectPalette(palette.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppTheme.accent.withOpacity(0.12)
                      : AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isActive
                        ? AppTheme.accent
                        : AppTheme.border,
                    width: isActive ? 1.5 : 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title row
                    Row(
                      children: [
                        Text(palette.emoji,
                            style: const TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            palette.name,
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        if (isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.accent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Active',
                              style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      palette.description,
                      style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 12),

                    // Color swatches
                    Row(
                      children: palette.colors
                          .map((c) => Expanded(
                                child: Container(
                                  height: 8,
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 2),
                                  decoration: BoxDecoration(
                                    color: c,
                                    borderRadius:
                                        BorderRadius.circular(4),
                                  ),
                                ),
                              ))
                          .toList(),
                    ),

                    const SizedBox(height: 8),

                    // Mood labels
                    Row(
                      children: palette.moodLabels
                          .map((label) => Expanded(
                                child: Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                      fontSize: 8,
                                      color: AppTheme.textMuted),
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
