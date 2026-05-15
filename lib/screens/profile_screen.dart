import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/firebase_storage_service.dart' as fss;
import '../services/storage_service.dart';
import '../services/theme_service.dart';
import '../models/palette_model.dart';
import '../theme/app_theme.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // ── State ─────────────────────────────────────────────────────────────────
  UserModel? _userModel;
  bool _loadingProfile = true;
  bool _uploadingPhoto = false;
  bool _loggingOut = false;

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchUserProfile();
  }

  // ── Data Loading ──────────────────────────────────────────────────────────

  Future<void> _fetchUserProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _loadingProfile = false);
      return;
    }
    try {
      final user = await DatabaseService.instance.getUser(uid);
      if (mounted) {
        setState(() {
          _userModel = user;
          _loadingProfile = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingProfile = false);
        _showSnackBar('Could not load profile.', isError: true);
      }
    }
  }

  // ── Profile Picture Upload ────────────────────────────────────────────────

  Future<void> _pickAndUploadPhoto() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      // 1. Pick image from gallery
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 512,
      );
      if (picked == null || !mounted) return;

      setState(() => _uploadingPhoto = true);

      // 2. Upload to Firebase Storage via StorageService
      final file = File(picked.path);
      final downloadUrl =
          await fss.StorageService.instance.uploadProfilePicture(uid, file);

      // 3. Persist new URL to Firestore via DatabaseService
      await DatabaseService.instance
          .updateUserProfilePicture(uid, downloadUrl);

      // 4. Update local state
      if (mounted) {
        setState(() {
          _userModel = _userModel?.copyWith(photoUrl: downloadUrl);
          _uploadingPhoto = false;
        });
        _showSnackBar('Profile photo updated! 🎉');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _uploadingPhoto = false);
        _showSnackBar('Upload failed. Please try again.', isError: true);
      }
    }
  }

  // ── Logout ────────────────────────────────────────────────────────────────

  Future<void> _handleLogout() async {
    final confirmed = await _showLogoutDialog();
    if (!confirmed || !mounted) return;

    setState(() => _loggingOut = true);
    try {
      await AuthService.instance.logout();
      // AuthWrapper's StreamBuilder automatically navigates to LoginScreen
    } catch (e) {
      if (mounted) {
        setState(() => _loggingOut = false);
        _showSnackBar('Sign out failed. Try again.', isError: true);
      }
    }
  }

  Future<bool> _showLogoutDialog() async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.surface,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            icon: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.logout_rounded,
                  color: Colors.redAccent, size: 28),
            ),
            title: Text('Sign Out',
                textAlign: TextAlign.center,
                style: GoogleFonts.spaceGrotesk(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 18)),
            content: Text(
              'Your data is safely stored in the cloud.\nYou can sign back in any time.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  color: AppTheme.textSecondary, height: 1.6),
            ),
            actionsAlignment: MainAxisAlignment.center,
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, false),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppTheme.border),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 28, vertical: 12),
                ),
                child: Text('Cancel',
                    style: GoogleFonts.inter(
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 28, vertical: 12),
                ),
                child: Text('Sign Out',
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ) ??
        false;
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            style: GoogleFonts.inter(
                color: Colors.white, fontWeight: FontWeight.w500)),
        backgroundColor:
            isError ? Colors.red.shade700 : const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_loggingOut) {
      return const Scaffold(
        backgroundColor: AppTheme.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppTheme.accent),
              SizedBox(height: 16),
              Text('Signing out…',
                  style: TextStyle(color: AppTheme.textSecondary)),
            ],
          ),
        ),
      );
    }

    if (_loadingProfile) {
      return const Scaffold(
        backgroundColor: AppTheme.background,
        body: Center(
            child: CircularProgressIndicator(color: AppTheme.accent)),
      );
    }

    final fbUser = FirebaseAuth.instance.currentUser;
    final displayName =
        _userModel?.displayName ?? fbUser?.displayName ?? 'User';
    final email = _userModel?.email ?? fbUser?.email ?? '';
    final photoUrl = _userModel?.photoUrl ?? fbUser?.photoURL;

    // Stats
    final now = DateTime.now();
    final entries =
        StorageService.getAllEntriesForMonth(now.year, now.month);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final palette = getPaletteById(StorageService.getActivePaletteId());
    final streak = _computeStreak(now);
    final isDark = ThemeService.instance.isDark;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.accent,
          backgroundColor: AppTheme.surface,
          onRefresh: _fetchUserProfile,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            children: [
              // ── Avatar Section ───────────────────────────────────────────
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Gradient ring
                    Container(
                      width: 104,
                      height: 104,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFF7B61FF), Color(0xFF4285F4)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                              color: AppTheme.accentGlow,
                              blurRadius: 24,
                              spreadRadius: 2)
                        ],
                      ),
                    ),
                    // Photo circle
                    GestureDetector(
                      onTap: _uploadingPhoto ? null : _pickAndUploadPhoto,
                      child: SizedBox(
                        width: 98,
                        height: 98,
                        child: ClipOval(
                          child: _uploadingPhoto
                              ? Container(
                                  color: AppTheme.surface,
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                        color: AppTheme.accent,
                                        strokeWidth: 2.5),
                                  ),
                                )
                              : _buildAvatarImage(photoUrl, displayName),
                        ),
                      ),
                    ),
                    // Edit badge
                    if (!_uploadingPhoto)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _pickAndUploadPhoto,
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: AppTheme.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: AppTheme.background, width: 2),
                            ),
                            child: const Icon(Icons.edit_rounded,
                                color: Colors.white, size: 14),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Name & Email
              Center(
                child: Column(
                  children: [
                    Text(displayName,
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary)),
                    const SizedBox(height: 4),
                    Text(email,
                        style: GoogleFonts.inter(
                            fontSize: 13, color: AppTheme.textSecondary)),
                    const SizedBox(height: 8),
                    // Provider badge
                    _ProviderBadge(fbUser: fbUser),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── Stats Row ────────────────────────────────────────────────
              Row(
                children: [
                  _StatCard(
                      label: 'This Month',
                      value: '${entries.length}/$daysInMonth',
                      icon: Icons.calendar_month_rounded,
                      color: AppTheme.accent),
                  const SizedBox(width: 12),
                  _StatCard(
                      label: 'Streak',
                      value: '🔥 $streak',
                      icon: Icons.local_fire_department_rounded,
                      color: const Color(0xFFFF6B35)),
                  const SizedBox(width: 12),
                  _StatCard(
                      label: 'Palette',
                      value: palette.emoji,
                      icon: Icons.palette_rounded,
                      color: const Color(0xFF4CAF50)),
                ],
              ),

              const SizedBox(height: 28),

              // ── Appearance ───────────────────────────────────────────────
              _SectionLabel('APPEARANCE'),
              const SizedBox(height: 10),

              // Dark mode toggle (SwitchListTile)
              _SettingsCard(
                child: SwitchListTile.adaptive(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  secondary: _IconBadge(
                    icon: isDark
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    color: isDark
                        ? const Color(0xFF7B61FF)
                        : const Color(0xFFFFA726),
                  ),
                  title: Text('Dark Mode',
                      style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary)),
                  subtitle: Text(isDark ? 'Currently dark' : 'Currently light',
                      style: GoogleFonts.inter(
                          fontSize: 11, color: AppTheme.textMuted)),
                  value: isDark,
                  activeThumbColor: AppTheme.accent,
                  activeTrackColor: AppTheme.accent.withValues(alpha: 0.4),
                  onChanged: (_) {
                    HapticFeedback.selectionClick();
                    ThemeService.instance.toggle();
                    setState(() {});
                  },
                ),
              ),

              const SizedBox(height: 10),

              // Colour palette picker
              _SettingsCard(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SettingsScreen()),
                  );
                  setState(() {});
                },
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  leading: _IconBadge(
                      icon: Icons.palette_outlined,
                      color: const Color(0xFF4CAF50)),
                  title: Text('Colour Palette',
                      style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary)),
                  subtitle: Text('${palette.emoji} ${palette.name}',
                      style: GoogleFonts.inter(
                          fontSize: 11, color: AppTheme.textMuted)),
                  trailing: const Icon(Icons.chevron_right_rounded,
                      color: AppTheme.textMuted),
                ),
              ),

              const SizedBox(height: 28),

              // ── Account ──────────────────────────────────────────────────
              _SectionLabel('ACCOUNT'),
              const SizedBox(height: 10),

              _SettingsCard(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  leading: _IconBadge(
                      icon: Icons.person_outline_rounded,
                      color: AppTheme.accent),
                  title: Text('Display Name',
                      style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary)),
                  subtitle: Text(displayName,
                      style: GoogleFonts.inter(
                          fontSize: 11, color: AppTheme.textMuted)),
                ),
              ),
              const SizedBox(height: 8),

              _SettingsCard(
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  leading: _IconBadge(
                      icon: Icons.email_outlined,
                      color: const Color(0xFF4285F4)),
                  title: Text('Email Address',
                      style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary)),
                  subtitle: Text(email,
                      style: GoogleFonts.inter(
                          fontSize: 11, color: AppTheme.textMuted)),
                ),
              ),

              const SizedBox(height: 28),

              // ── Session ──────────────────────────────────────────────────
              _SectionLabel('SESSION'),
              const SizedBox(height: 10),

              // Log Out button
              GestureDetector(
                onTap: _handleLogout,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(16),
                    border:
                        Border.all(color: Colors.red.withOpacity(0.25)),
                  ),
                  child: ListTile(
                    leading: _IconBadge(
                        icon: Icons.logout_rounded,
                        color: Colors.redAccent),
                    title: Text('Sign Out',
                        style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.redAccent)),
                    subtitle: Text('Clear session & return to login',
                        style: GoogleFonts.inter(
                            fontSize: 11,
                            color: Colors.redAccent.withOpacity(0.7))),
                    trailing: const Icon(Icons.chevron_right_rounded,
                        color: Colors.redAccent),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Version footer
              Center(
                child: Text('How\'s your day? · v1.0.0',
                    style: GoogleFonts.inter(
                        fontSize: 11, color: AppTheme.textMuted)),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ── Avatar image builder ──────────────────────────────────────────────────

  Widget _buildAvatarImage(String? photoUrl, String displayName) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      return Image.network(
        photoUrl,
        fit: BoxFit.cover,
        width: 98,
        height: 98,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return Container(
            color: AppTheme.surface,
            child: const Center(
              child: CircularProgressIndicator(
                  color: AppTheme.accent, strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (_, __, ___) => _fallbackAvatar(displayName),
      );
    }
    return _fallbackAvatar(displayName);
  }

  Widget _fallbackAvatar(String name) {
    return Container(
      color: AppTheme.surface,
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: GoogleFonts.spaceGrotesk(
            fontSize: 38,
            fontWeight: FontWeight.w800,
            color: AppTheme.accent),
      ),
    );
  }

  // ── Streak ────────────────────────────────────────────────────────────────

  int _computeStreak(DateTime now) {
    int streak = 0;
    var day = DateTime(now.year, now.month, now.day);
    while (StorageService.getEntry(day) != null) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reusable sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _ProviderBadge extends StatelessWidget {
  final User? fbUser;
  const _ProviderBadge({required this.fbUser});

  @override
  Widget build(BuildContext context) {
    final provider = fbUser?.providerData.firstOrNull?.providerId ?? '';
    final label = provider == 'google.com'
        ? 'Signed in with Google'
        : provider.isNotEmpty
            ? 'Signed in with $provider'
            : 'Signed in';
    final icon =
        provider == 'google.com' ? Icons.g_mobiledata : Icons.verified_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF4285F4)),
          const SizedBox(width: 5),
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 11, color: AppTheme.textSecondary)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(value,
                textAlign: TextAlign.center,
                style: GoogleFonts.spaceGrotesk(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary)),
            const SizedBox(height: 3),
            Text(label,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    fontSize: 9, color: AppTheme.textMuted)),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppTheme.textMuted,
            letterSpacing: 1.5));
  }
}

class _SettingsCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _SettingsCard({required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: child,
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  const _IconBadge({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 17),
    );
  }
}
