import 'dart:io';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/day_entry.dart';
import '../models/palette_model.dart';
import '../services/database_service.dart';
import '../services/firebase_storage_service.dart' as fss;
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/pixel_tile.dart';
import 'monthly_wrapped_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late DateTime _now;
  late int _daysInMonth;
  late int _firstWeekdayOffset;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _refresh();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..forward();
    _fadeAnim =
        CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    _now = DateTime.now();
    _daysInMonth = DateTime(_now.year, _now.month + 1, 0).day;
    _firstWeekdayOffset = DateTime(_now.year, _now.month, 1).weekday % 7;
  }

  String _greeting() {
    final h = _now.hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _firstName() {
    final name =
        FirebaseAuth.instance.currentUser?.displayName ?? 'there';
    return name.split(' ').first;
  }

  void _openSheet() {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (_) => _SelfieEntrySheet(onSaved: () {
        if (mounted) setState(_refresh);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = getPaletteById(StorageService.getActivePaletteId());
    final entries =
        StorageService.getAllEntriesForMonth(_now.year, _now.month);
    final hasToday = StorageService.hasEntryToday();
    final totalCells = _firstWeekdayOffset + _daysInMonth;
    final progress = entries.length / _daysInMonth;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 14, 0),
              child: FadeTransition(
                opacity: _fadeAnim,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_greeting(),
                              style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: isDark
                                      ? AppTheme.textSecondary
                                      : const Color(0xFF888888))),
                          const SizedBox(height: 2),
                          Text(_firstName(),
                              style: GoogleFonts.spaceGrotesk(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? AppTheme.textPrimary
                                      : const Color(0xFF111111),
                                  letterSpacing: -0.5)),
                        ],
                      ),
                    ),
                    _ProgressRing(progress: progress, filled: entries.length),
                    IconButton(
                        icon: Icon(Icons.palette_outlined,
                            color: isDark
                                ? AppTheme.textSecondary
                                : const Color(0xFF888888),
                            size: 22),
                        onPressed: () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const SettingsScreen()));
                          if (mounted) setState(() {});
                        }),
                    IconButton(
                        icon: Icon(Icons.auto_awesome_rounded,
                            color: isDark
                                ? AppTheme.textSecondary
                                : const Color(0xFF888888),
                            size: 22),
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    const MonthlyWrappedScreen()))),
                  ],
                ),
              ),
            ),

            // ── Month + palette chip ─────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              child: Row(
                children: [
                  Text(DateFormat('MMMM yyyy').format(_now),
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppTheme.textPrimary
                              : const Color(0xFF111111))),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppTheme.surface
                          : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: isDark
                              ? AppTheme.border
                              : const Color(0xFFE0E0E0)),
                    ),
                    child: Text('${palette.emoji} ${palette.name}',
                        style: GoogleFonts.inter(
                            fontSize: 11,
                            color: isDark
                                ? AppTheme.textSecondary
                                : const Color(0xFF888888))),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Day labels ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: const ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                    .map((d) => Expanded(
                          child: Text(d,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                  fontSize: 10,
                                  color: AppTheme.textMuted,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5)),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 8),

            // ── Pixel grid ───────────────────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 5,
                          crossAxisSpacing: 5),
                  itemCount: totalCells,
                  itemBuilder: (context, i) {
                    if (i < _firstWeekdayOffset) {
                      return const SizedBox.shrink();
                    }
                    final day = i - _firstWeekdayOffset + 1;
                    final date = DateTime(_now.year, _now.month, day);
                    final isToday = day == _now.day;
                    final isFuture = date.isAfter(_now);
                    final entry = StorageService.getEntry(date);
                    return PixelTile(
                      color: entry != null
                          ? palette.colorForMood(entry.moodIndex)
                          : null,
                      emoji: entry?.emoji,
                      isToday: isToday,
                      isFuture: isFuture,
                      onTap: isToday && !hasToday ? _openSheet : null,
                    );
                  },
                ),
              ),
            ),

            // ── CTA Card ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: hasToday ? _DoneCard(isDark: isDark) : _LogCard(onTap: _openSheet, isDark: isDark),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CTA Cards
// ─────────────────────────────────────────────────────────────────────────────

class _LogCard extends StatelessWidget {
  final VoidCallback onTap;
  final bool isDark;
  const _LogCard({required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            AppTheme.accent.withValues(alpha: 0.15),
            AppTheme.accent.withValues(alpha: 0.04),
          ]),
          borderRadius: BorderRadius.circular(18),
          border:
              Border.all(color: AppTheme.accent.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.camera_alt_rounded,
                  color: AppTheme.accent, size: 20),
            ),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Log Today',
                  style: GoogleFonts.spaceGrotesk(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppTheme.textPrimary
                          : const Color(0xFF111111))),
              Text("Take your daily selfie",
                  style: GoogleFonts.inter(
                      fontSize: 12,
                      color: isDark
                          ? AppTheme.textSecondary
                          : const Color(0xFF888888))),
            ]),
            const Spacer(),
            const Icon(Icons.chevron_right_rounded,
                color: AppTheme.accent),
          ],
        ),
      ),
    );
  }
}

class _DoneCard extends StatelessWidget {
  final bool isDark;
  const _DoneCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF2E7D32).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: const Color(0xFF2E7D32).withValues(alpha: 0.22)),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.check_circle_rounded,
            color: Color(0xFF4CAF50), size: 16),
        const SizedBox(width: 8),
        Text("Today's selfie is saved ✨",
            style: GoogleFonts.inter(
                fontSize: 13,
                color: isDark
                    ? AppTheme.textSecondary
                    : const Color(0xFF666666))),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Progress Ring
// ─────────────────────────────────────────────────────────────────────────────

class _ProgressRing extends StatelessWidget {
  final double progress;
  final int filled;
  const _ProgressRing({required this.progress, required this.filled});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
              size: const Size(44, 44),
              painter: _RingPainter(progress: progress)),
          Text('$filled',
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.accent)),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  const _RingPainter({required this.progress});
  @override
  void paint(Canvas canvas, Size size) {
    const sw = 3.0;
    final c = Offset(size.width / 2, size.height / 2);
    final r = (size.width - sw) / 2;
    canvas.drawCircle(
        c, r, Paint()..color = AppTheme.border..style = PaintingStyle.stroke..strokeWidth = sw);
    canvas.drawArc(
        Rect.fromCircle(center: c, radius: r),
        -math.pi / 2, 2 * math.pi * progress, false,
        Paint()..color = AppTheme.accent..style = PaintingStyle.stroke..strokeWidth = sw..strokeCap = StrokeCap.round);
  }
  @override
  bool shouldRepaint(covariant _RingPainter o) => o.progress != progress;
}

// ─────────────────────────────────────────────────────────────────────────────
// Selfie Entry Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _SelfieEntrySheet extends StatefulWidget {
  final VoidCallback onSaved;
  const _SelfieEntrySheet({required this.onSaved});
  @override
  State<_SelfieEntrySheet> createState() => _SelfieEntrySheetState();
}

class _SelfieEntrySheetState extends State<_SelfieEntrySheet> {
  File? _selfie;
  final _noteCtrl = TextEditingController();
  int _moodIndex = -1;
  String? _emoji;
  bool _saving = false;
  bool _pickingCamera = false;
  final _picker = ImagePicker();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _takeSelfie() async {
    setState(() => _pickingCamera = true);
    try {
      final picked = await _picker.pickImage(
          source: ImageSource.camera,
          preferredCameraDevice: CameraDevice.front,
          imageQuality: 80,
          maxWidth: 1080);
      if (picked != null && mounted) {
        setState(() {
          _selfie = File(picked.path);
          _pickingCamera = false;
        });
      } else {
        setState(() => _pickingCamera = false);
      }
    } catch (_) {
      setState(() => _pickingCamera = false);
    }
  }

  Future<void> _retake() => _takeSelfie();

  Future<void> _save() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (_selfie == null) {
      _snack('Please take your selfie first 📸', isError: true);
      return;
    }

    setState(() => _saving = true);
    HapticFeedback.lightImpact();

    try {
      final now = DateTime.now();
      final dateKey =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // 1. Upload selfie to Firebase Storage
      final photoUrl = await fss.StorageService.instance
          .uploadProfilePicture(user.uid, _selfie!);

      // 2. Save local Hive entry (mood defaults to 0 if not picked)
      final entry = DayEntry(
          date: now,
          moodIndex: _moodIndex < 0 ? 0 : _moodIndex,
          emoji: _emoji ?? '📸');
      await StorageService.saveEntry(entry);

      // 3. Persist to Firestore via DatabaseService
      await DatabaseService.instance.addPixel(
        uid: user.uid,
        displayName: user.displayName ?? '',
        content: _noteCtrl.text.trim(),
        moodIndex: _moodIndex < 0 ? 0 : _moodIndex,
        emoji: _emoji ?? '📸',
        date: dateKey,
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onSaved();
      _snack("Today's selfie saved! ✨");
    } catch (e) {
      setState(() => _saving = false);
      _snack('Save failed. Try again.', isError: true);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg,
          style: GoogleFonts.inter(
              color: Colors.white, fontWeight: FontWeight.w500)),
      backgroundColor:
          isError ? Colors.red.shade700 : const Color(0xFF2E7D32),
      behavior: SnackBarBehavior.floating,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF141414) : Colors.white;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: AppTheme.border,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 18),

            // Title row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                children: [
                  Text("How's your day?",
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppTheme.textPrimary
                              : const Color(0xFF111111))),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppTheme.surface
                            : const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.close_rounded,
                          color: AppTheme.textMuted, size: 16),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Selfie preview / camera button ─────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: _selfie != null
                  ? _SelfiePreview(
                      file: _selfie!, onRetake: _retake)
                  : _CameraButton(
                      isLoading: _pickingCamera, onTap: _takeSelfie),
            ),

            const SizedBox(height: 18),

            // ── Journal TextFormField ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? AppTheme.surface
                      : const Color(0xFFF7F7F7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: isDark
                          ? AppTheme.border
                          : const Color(0xFFE8E8E8)),
                ),
                child: TextField(
                  controller: _noteCtrl,
                  maxLines: 3,
                  maxLength: 280,
                  style: GoogleFonts.inter(
                      fontSize: 14,
                      color: isDark
                          ? AppTheme.textPrimary
                          : const Color(0xFF111111)),
                  decoration: InputDecoration(
                    hintText:
                        'Write something about your day… (optional)',
                    hintStyle: GoogleFonts.inter(
                        fontSize: 13, color: AppTheme.textMuted),
                    counterStyle: GoogleFonts.inter(
                        fontSize: 10, color: AppTheme.textMuted),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),

            // ── Save button ────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    disabledBackgroundColor:
                        AppTheme.accent.withValues(alpha: 0.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text('Save Today ✨',
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Camera button & selfie preview
// ─────────────────────────────────────────────────────────────────────────────

class _CameraButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;
  const _CameraButton({required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: AppTheme.accent.withValues(alpha: 0.35),
              style: BorderStyle.solid,
              width: 1.5),
        ),
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppTheme.accent))
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.camera_alt_rounded,
                        color: AppTheme.accent, size: 30),
                  ),
                  const SizedBox(height: 12),
                  Text('Take Selfie',
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.accent)),
                  const SizedBox(height: 4),
                  Text('Tap to open camera',
                      style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppTheme.textSecondary)),
                ],
              ),
      ),
    );
  }
}

class _SelfiePreview extends StatelessWidget {
  final File file;
  final VoidCallback onRetake;
  const _SelfiePreview({required this.file, required this.onRetake});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.file(file,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover),
        ),
        Positioned(
          bottom: 10,
          right: 10,
          child: GestureDetector(
            onTap: onRetake,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.refresh_rounded,
                    color: Colors.white, size: 15),
                const SizedBox(width: 5),
                Text('Retake',
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.white,
                        fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}
