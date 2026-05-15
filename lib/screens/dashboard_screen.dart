import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';

/// Root dashboard shell that owns the BottomNavigationBar and IndexedStack.
///
/// Design decisions:
/// - [IndexedStack] keeps all three tabs mounted at all times, preserving
///   scroll positions and stream subscriptions when switching.
/// - The FAB is intentionally removed here — HomeScreen manages its own FAB
///   and bottom-sheet entry modal, giving it full control over refresh state.
/// - The nav bar listens to [ThemeService.themeNotifier] so its background
///   colour updates instantly when the user toggles dark/light mode in Profile.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  /// All three tab pages — created once and kept alive in IndexedStack.
  static const List<Widget> _pages = [
    HomeScreen(),
    HistoryScreen(),
    ProfileScreen(),
  ];

  void _onTabTapped(int index) {
    if (index == _selectedIndex) return; // no-op on same tab
    HapticFeedback.selectionClick();
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    // ValueListenableBuilder ensures the nav bar re-renders when the theme
    // changes, without rebuilding any of the tab page content.
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.instance.themeNotifier,
      builder: (context, _, __) {
        final isDark = ThemeService.instance.isDark;
        final navBg =
            isDark ? const Color(0xFF121212) : const Color(0xFFFAFAFA);
        final navBorder =
            isDark ? AppTheme.border : const Color(0xFFE0E0E0);

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,

          // IndexedStack: all pages mounted simultaneously
          body: IndexedStack(
            index: _selectedIndex,
            children: _pages,
          ),

          // Custom bottom navigation bar (theme-aware)
          bottomNavigationBar: _PixelDayNavBar(
            selectedIndex: _selectedIndex,
            onTap: _onTabTapped,
            backgroundColor: navBg,
            borderColor: navBorder,
            isDark: isDark,
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Custom Premium Navigation Bar
// ─────────────────────────────────────────────────────────────────────────────

class _PixelDayNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;
  final Color backgroundColor;
  final Color borderColor;
  final bool isDark;

  const _PixelDayNavBar({
    required this.selectedIndex,
    required this.onTap,
    required this.backgroundColor,
    required this.borderColor,
    required this.isDark,
  });

  static const _items = [
    (
      icon: Icons.grid_view_outlined,
      activeIcon: Icons.grid_view_rounded,
      label: 'Home',
    ),
    (
      icon: Icons.history_rounded,
      activeIcon: Icons.history_rounded,
      label: 'History',
    ),
    (
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final textMuted =
        isDark ? AppTheme.textMuted : const Color(0xFF9E9E9E);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          top: BorderSide(color: borderColor, width: 0.5),
        ),
        // Subtle shadow in light mode for depth
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 12,
                  offset: const Offset(0, -2),
                ),
              ],
      ),
      child: Padding(
        padding: EdgeInsets.only(
          top: 10,
          bottom: bottomPad > 0 ? bottomPad : 12,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(_items.length, (index) {
            final item = _items[index];
            final isSelected = selectedIndex == index;

            return Expanded(
              child: GestureDetector(
                onTap: () => onTap(index),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.accent.withOpacity(0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon with animated switch
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        transitionBuilder: (child, anim) =>
                            ScaleTransition(scale: anim, child: child),
                        child: Icon(
                          isSelected ? item.activeIcon : item.icon,
                          key: ValueKey('${item.label}_$isSelected'),
                          color: isSelected
                              ? AppTheme.accent
                              : textMuted,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Label
                      Text(
                        item.label,
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: isSelected ? AppTheme.accent : textMuted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      // Active indicator dot
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                        width: isSelected ? 4 : 0,
                        height: isSelected ? 4 : 0,
                        decoration: BoxDecoration(
                          color: AppTheme.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
