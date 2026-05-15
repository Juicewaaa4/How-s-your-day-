import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/day_entry.dart';
import '../models/palette_model.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class MonthlyWrappedScreen extends StatefulWidget {
  const MonthlyWrappedScreen({super.key});

  @override
  State<MonthlyWrappedScreen> createState() => _MonthlyWrappedScreenState();
}

class _MonthlyWrappedScreenState extends State<MonthlyWrappedScreen> {
  late DateTime _now;
  late int _daysInMonth;
  late int _firstWeekdayOffset;
  late List<DayEntry?> _daySlots;  // index 0 = day 1
  late PaletteModel _palette;
  bool _summaryVisible = false;

  // Aggregated stats
  late String _topMoodLabel;
  late Color _topMoodColor;
  late int _topMoodCount;
  late String _topEmoji;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _daysInMonth = DateTime(_now.year, _now.month + 1, 0).day;
    _firstWeekdayOffset = DateTime(_now.year, _now.month, 1).weekday % 7;
    _palette = getPaletteById(StorageService.getActivePaletteId());

    _daySlots = List.generate(_daysInMonth, (i) {
      return StorageService.getEntry(DateTime(_now.year, _now.month, i + 1));
    });

    _computeStats();

    // Show summary after all pixels have animated in
    final animDuration = 50 * _daysInMonth + 600;
    Future.delayed(Duration(milliseconds: animDuration), () {
      if (mounted) setState(() => _summaryVisible = true);
    });
  }

  void _computeStats() {
    final moodCounts = <int, int>{};
    final emojiCounts = <String, int>{};

    for (final entry in _daySlots) {
      if (entry == null) continue;
      moodCounts[entry.moodIndex] =
          (moodCounts[entry.moodIndex] ?? 0) + 1;
      emojiCounts[entry.emoji] =
          (emojiCounts[entry.emoji] ?? 0) + 1;
    }

    if (moodCounts.isEmpty) {
      _topMoodLabel = 'None';
      _topMoodColor = AppTheme.accent;
      _topMoodCount = 0;
      _topEmoji = '🌙';
      return;
    }

    final topMoodEntry =
        moodCounts.entries.reduce((a, b) => a.value > b.value ? a : b);
    _topMoodLabel = _palette.moodLabels[topMoodEntry.key];
    _topMoodColor = _palette.colorForMood(topMoodEntry.key);
    _topMoodCount = topMoodEntry.value;

    _topEmoji = emojiCounts.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
  }

  @override
  Widget build(BuildContext context) {
    final totalCells = _firstWeekdayOffset + _daysInMonth;
    final month = DateFormat('MMMM yyyy').format(_now);
    final filledCount = _daySlots.where((e) => e != null).length;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        title: Text(
          '$month Wrapped',
          style: GoogleFonts.spaceGrotesk(
              fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: AppTheme.textSecondary, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Subtitle
            Text(
              '$filledCount days logged this month',
              style: AppTheme.body,
            ).animate().fadeIn(duration: 400.ms),
            const SizedBox(height: 20),

            // Day labels
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: const ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                  .map((d) => Expanded(
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: AppTheme.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ))
                  .toList(),
            ).animate().fadeIn(delay: 200.ms),
            const SizedBox(height: 10),

            // Animated Pixel Grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 5,
                crossAxisSpacing: 5,
              ),
              itemCount: totalCells,
              itemBuilder: (context, index) {
                if (index < _firstWeekdayOffset) {
                  return const SizedBox.shrink();
                }

                final day = index - _firstWeekdayOffset;
                final entry = _daySlots[day];
                final delay = Duration(milliseconds: 50 * day + 300);

                Widget tile = _WrappedPixel(
                  color: entry != null
                      ? _palette.colorForMood(entry.moodIndex)
                      : null,
                  emoji: entry?.emoji,
                );

                return tile
                    .animate(delay: delay)
                    .scale(
                      begin: const Offset(0, 0),
                      end: const Offset(1, 1),
                      duration: 300.ms,
                      curve: Curves.elasticOut,
                    )
                    .fadeIn(duration: 200.ms);
              },
            ),

            const SizedBox(height: 36),

            // Summary card — fades in after grid completes
            AnimatedOpacity(
              opacity: _summaryVisible ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 600),
              child: AnimatedSlide(
                offset: _summaryVisible ? Offset.zero : const Offset(0, 0.1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOut,
                child: _SummaryCard(
                  topMoodLabel: _topMoodLabel,
                  topMoodColor: _topMoodColor,
                  topMoodCount: _topMoodCount,
                  topEmoji: _topEmoji,
                  filledCount: filledCount,
                  totalDays: _daysInMonth,
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Individual animated pixel in the Wrapped grid
// ─────────────────────────────────────────────────────────────────────────────

class _WrappedPixel extends StatelessWidget {
  final Color? color;
  final String? emoji;

  const _WrappedPixel({this.color, this.emoji});

  @override
  Widget build(BuildContext context) {
    final hasEntry = color != null && emoji != null;
    return Container(
      decoration: BoxDecoration(
        color: hasEntry ? color!.withOpacity(0.85) : const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: hasEntry
              ? color!.withOpacity(0.35)
              : const Color(0xFF262626),
        ),
        boxShadow: hasEntry
            ? [BoxShadow(color: color!.withOpacity(0.3), blurRadius: 6)]
            : null,
      ),
      child: hasEntry
          ? Center(
              child: Text(emoji!, style: const TextStyle(fontSize: 11)))
          : null,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Summary card shown after animation
// ─────────────────────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final String topMoodLabel;
  final Color topMoodColor;
  final int topMoodCount;
  final String topEmoji;
  final int filledCount;
  final int totalDays;

  const _SummaryCard({
    required this.topMoodLabel,
    required this.topMoodColor,
    required this.topMoodCount,
    required this.topEmoji,
    required this.filledCount,
    required this.totalDays,
  });

  @override
  Widget build(BuildContext context) {
    if (filledCount == 0) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          children: [
            const Text('🌙', style: TextStyle(fontSize: 36)),
            const SizedBox(height: 12),
            Text('No entries this month yet.',
                style: AppTheme.body, textAlign: TextAlign.center),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: topMoodColor.withOpacity(0.1),
            blurRadius: 30,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              const Text('✨ ', style: TextStyle(fontSize: 18)),
              Text(
                'Your Month in Pixels',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Dominant mood
          _StatRow(
            emoji: '🎨',
            label: 'Dominant mood',
            value: topMoodLabel,
            valueColor: topMoodColor,
          ),
          const SizedBox(height: 12),

          // Great days count
          _StatRow(
            emoji: '📅',
            label: '$topMoodLabel days',
            value: '$topMoodCount day${topMoodCount == 1 ? '' : 's'}',
            valueColor: topMoodColor,
          ),
          const SizedBox(height: 12),

          // Top activity
          _StatRow(
            emoji: topEmoji,
            label: 'Top activity',
            value: topEmoji,
            valueColor: AppTheme.textPrimary,
          ),
          const SizedBox(height: 12),

          // Consistency
          _StatRow(
            emoji: '🔥',
            label: 'Days logged',
            value: '$filledCount / $totalDays',
            valueColor: AppTheme.textPrimary,
          ),

          const SizedBox(height: 18),

          // Motivational footer
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: topMoodColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: topMoodColor.withOpacity(0.3)),
            ),
            child: Text(
              '"$topMoodCount $topMoodLabel days — keep painting your story! $topEmoji"',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: topMoodColor,
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;
  final Color valueColor;

  const _StatRow({
    required this.emoji,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label,
              style: GoogleFonts.inter(
                  fontSize: 13, color: AppTheme.textSecondary)),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
