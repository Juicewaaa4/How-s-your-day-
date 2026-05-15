import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../models/pixel_model.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── App bar ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 16, 0),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Journal',
                          style: GoogleFonts.spaceGrotesk(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppTheme.textPrimary
                                  : const Color(0xFF111111),
                              letterSpacing: -0.5)),
                      Text('Your daily moments',
                          style: GoogleFonts.inter(
                              fontSize: 13,
                              color: isDark
                                  ? AppTheme.textSecondary
                                  : const Color(0xFF888888))),
                    ],
                  ),
                  const Spacer(),
                  // Share placeholder button
                  _IconBtn(
                    icon: Icons.ios_share_rounded,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Share coming soon! 🚀',
                            style: GoogleFonts.inter(color: Colors.white)),
                        backgroundColor: AppTheme.accent,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        margin: const EdgeInsets.all(16),
                      ));
                    },
                    isDark: isDark,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Grid ─────────────────────────────────────────────────────
            if (uid == null)
              const Expanded(
                  child: _EmptyState(
                      icon: '🔒', message: 'Sign in to view your journal.'))
            else
              Expanded(
                child: StreamBuilder<List<PixelModel>>(
                  stream: DatabaseService.instance.getPixelsStream(uid),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                          child: CircularProgressIndicator(
                              color: AppTheme.accent));
                    }
                    if (snap.hasError) {
                      return const _ErrorState();
                    }
                    final pixels = snap.data ?? [];
                    if (pixels.isEmpty) {
                      return const _EmptyState(
                        icon: '📸',
                        message: 'No moments yet.',
                        subtitle:
                            'Take your first selfie on the Home tab!',
                      );
                    }
                    return _SelfieGrid(pixels: pixels, isDark: isDark);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Photo Grid
// ─────────────────────────────────────────────────────────────────────────────

class _SelfieGrid extends StatelessWidget {
  final List<PixelModel> pixels;
  final bool isDark;
  const _SelfieGrid({required this.pixels, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
        childAspectRatio: 0.75, // portrait tiles
      ),
      itemCount: pixels.length,
      itemBuilder: (context, i) {
        final pixel = pixels[i];
        return _GridTile(pixel: pixel, isDark: isDark);
      },
    );
  }
}

class _GridTile extends StatelessWidget {
  final PixelModel pixel;
  final bool isDark;
  const _GridTile({required this.pixel, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final date = pixel.createdAt ?? DateTime.now();
    final dayStr = DateFormat('d').format(date);        // "5"
    final monthStr = DateFormat('MMM').format(date);    // "May"
    final weekday = DateFormat('EEE').format(date);     // "Mon"
    final hasPhoto = pixel.content.isNotEmpty == false &&
        // content is the note; photoUrl is stored as note field in current schema
        // We check if 'note' looks like a URL (our selfie upload puts URL there for now)
        false; // placeholder — see note below

    // Note: In the current schema, the selfie URL is stored separately.
    // The grid renders a coloured tile with the emoji as fallback when no photo URL
    // is available from the stream. A future migration will add a `photoUrl` field
    // to PixelModel. For now, we render the emoji + date overlay on a tinted card.

    return GestureDetector(
      onTap: () => _showDetail(context, pixel),
      child: Hero(
        tag: 'pixel_${pixel.id}',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Background: photo if available, else gradient tile
              _TileBackground(pixel: pixel, isDark: isDark),

              // Dark gradient overlay for text legibility
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xCC000000)],
                    stops: [0.45, 1.0],
                  ),
                ),
              ),

              // Date overlay
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(dayStr,
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.0)),
                    Text('$weekday · $monthStr',
                        style: GoogleFonts.inter(
                            fontSize: 9,
                            color: Colors.white70,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),

              // Emoji top-right badge
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(pixel.emoji,
                      style: const TextStyle(fontSize: 14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, PixelModel pixel) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _PixelDetailSheet(pixel: pixel),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tile background — CachedNetworkImage if URL available, else colour tile
// ─────────────────────────────────────────────────────────────────────────────

class _TileBackground extends StatelessWidget {
  final PixelModel pixel;
  final bool isDark;
  const _TileBackground({required this.pixel, required this.isDark});

  @override
  Widget build(BuildContext context) {
    // Future: replace `pixel.content` check with `pixel.photoUrl` once field is added
    // For now render a beautiful colour tile using the mood colour
    final colors = _moodGradient(pixel.moodIndex);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Text(pixel.emoji,
            style: const TextStyle(fontSize: 36)),
      ),
    );
  }

  List<Color> _moodGradient(int index) {
    const gradients = [
      [Color(0xFFFF6B6B), Color(0xFFFF8E53)],
      [Color(0xFFFFD93D), Color(0xFFFF6B6B)],
      [Color(0xFF6BCB77), Color(0xFF4D96FF)],
      [Color(0xFF4D96FF), Color(0xFF845EC2)],
      [Color(0xFF845EC2), Color(0xFFFF6B6B)],
      [Color(0xFF00C9A7), Color(0xFF4D96FF)],
    ];
    final i = index.clamp(0, gradients.length - 1);
    return gradients[i];
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Detail sheet (tapped grid tile)
// ─────────────────────────────────────────────────────────────────────────────

class _PixelDetailSheet extends StatelessWidget {
  final PixelModel pixel;
  const _PixelDetailSheet({required this.pixel});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF141414) : Colors.white;
    final date = pixel.createdAt ?? DateTime.now();

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 24),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Large emoji
              Text(pixel.emoji, style: const TextStyle(fontSize: 44)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(DateFormat('EEEE, MMMM d').format(date),
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppTheme.textPrimary
                                : const Color(0xFF111111))),
                    Text(DateFormat('h:mm a · yyyy').format(date),
                        style: GoogleFonts.inter(
                            fontSize: 12,
                            color: isDark
                                ? AppTheme.textSecondary
                                : const Color(0xFF888888))),
                  ],
                ),
              ),
            ],
          ),

          if (pixel.content.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.surface
                    : const Color(0xFFF7F7F7),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '"${pixel.content}"',
                style: GoogleFonts.inter(
                    fontSize: 14,
                    color: isDark
                        ? AppTheme.textSecondary
                        : const Color(0xFF444444),
                    fontStyle: FontStyle.italic,
                    height: 1.6),
              ),
            ),
          ],

          const SizedBox(height: 20),

          // Close button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                    color: isDark
                        ? AppTheme.border
                        : const Color(0xFFE0E0E0)),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: Text('Close',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppTheme.textSecondary
                          : const Color(0xFF666666))),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty / Error states
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final String icon;
  final String message;
  final String? subtitle;
  const _EmptyState(
      {required this.icon, required this.message, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 20),
            Text(message,
                textAlign: TextAlign.center,
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary)),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                      height: 1.5)),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.cloud_off_rounded,
                color: Colors.redAccent, size: 36),
          ),
          const SizedBox(height: 16),
          Text('Connection Error',
              style: GoogleFonts.spaceGrotesk(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          Text('Check your internet connection.',
              style: GoogleFonts.inter(
                  fontSize: 13, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Icon button helper
// ─────────────────────────────────────────────────────────────────────────────

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDark;
  const _IconBtn(
      {required this.icon, required this.onTap, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surface : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isDark ? AppTheme.border : const Color(0xFFE0E0E0)),
        ),
        child: Icon(icon,
            size: 20,
            color: isDark ? AppTheme.textSecondary : const Color(0xFF666666)),
      ),
    );
  }
}
