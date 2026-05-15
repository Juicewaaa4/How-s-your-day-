import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  bool _isLoading = false;
  bool _emailSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleReset() async {
    setState(() => _isLoading = true);
    final result =
        await AuthService.instance.resetPassword(_emailController.text.trim());
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      setState(() => _emailSent = true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result.errorMessage ?? 'Something went wrong.',
            style: GoogleFonts.inter(color: Colors.white)),
        backgroundColor: const Color(0xFFE91E63),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isTablet = size.width >= 600;
    final double hPad = isTablet ? size.width * 0.18 : 28.0;
    final double subSize = isTablet ? 15.0 : 13.0;
    final double fieldH = isTablet ? 64.0 : 54.0;
    final double btnH = isTablet ? 62.0 : 56.0;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 24),
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(minHeight: constraints.maxHeight - 48),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Back button
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new_rounded,
                              color: AppTheme.textSecondary, size: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Icon
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.border),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.accent.withOpacity(0.2),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.lock_reset_rounded,
                            color: AppTheme.accent, size: 32),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Heading
                    Text(
                      _emailSent ? 'Check Your Email' : 'Forgot Password?',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.spaceGrotesk(
                          fontSize: isTablet ? 32.0 : 26.0,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 10),

                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      child: _emailSent
                          ? _SuccessBody(
                              email: _emailController.text.trim(),
                              subSize: subSize,
                              onBack: () => Navigator.of(context).pop(),
                            )
                          : _ResetForm(
                              controller: _emailController,
                              subSize: subSize,
                              fieldH: fieldH,
                              btnH: btnH,
                              isLoading: _isLoading,
                              isTablet: isTablet,
                              onSubmit: _handleReset,
                            ),
                    ),

                    const Spacer(),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Reset form (pre-submit state)
// ─────────────────────────────────────────────────────────────────────────────

class _ResetForm extends StatefulWidget {
  final TextEditingController controller;
  final double subSize;
  final double fieldH;
  final double btnH;
  final bool isLoading;
  final bool isTablet;
  final VoidCallback onSubmit;
  const _ResetForm(
      {required this.controller,
      required this.subSize,
      required this.fieldH,
      required this.btnH,
      required this.isLoading,
      required this.isTablet,
      required this.onSubmit});

  @override
  State<_ResetForm> createState() => _ResetFormState();
}

class _ResetFormState extends State<_ResetForm> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          "No worries! Enter your email and we'll send you a reset link.",
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
              fontSize: widget.subSize,
              color: AppTheme.textSecondary,
              height: 1.5),
        ),
        const SizedBox(height: 36),

        // Email field
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: widget.fieldH,
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: _focused
                    ? AppTheme.accent.withOpacity(0.7)
                    : AppTheme.border,
                width: _focused ? 1.5 : 1.0),
            boxShadow: _focused
                ? [BoxShadow(
                    color: AppTheme.accent.withOpacity(0.12), blurRadius: 14)]
                : null,
          ),
          child: Focus(
            onFocusChange: (v) => setState(() => _focused = v),
            child: TextField(
              controller: widget.controller,
              keyboardType: TextInputType.emailAddress,
              style: GoogleFonts.inter(
                  fontSize: 14, color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: 'Enter your email address',
                hintStyle: GoogleFonts.inter(
                    fontSize: 14, color: AppTheme.textMuted),
                prefixIcon: Icon(Icons.mail_outline_rounded,
                    color: _focused
                        ? AppTheme.accent
                        : AppTheme.textSecondary,
                    size: 20),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                    vertical: 16, horizontal: 16),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Send button
        Container(
          height: widget.btnH,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
                colors: [Color(0xFF7B61FF), Color(0xFF9C7EFF)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight),
            boxShadow: [
              BoxShadow(
                  color: AppTheme.accent.withOpacity(0.4),
                  blurRadius: 22,
                  offset: const Offset(0, 7))
            ],
          ),
          child: ElevatedButton(
            onPressed: widget.isLoading ? null : widget.onSubmit,
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16))),
            child: widget.isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white))
                : Text('Send Reset Link',
                    style: GoogleFonts.spaceGrotesk(
                        fontSize: widget.isTablet ? 18.0 : 16.0,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Success state shown after email is sent
// ─────────────────────────────────────────────────────────────────────────────

class _SuccessBody extends StatelessWidget {
  final String email;
  final double subSize;
  final VoidCallback onBack;
  const _SuccessBody(
      {required this.email, required this.subSize, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'A password reset link has been sent to:',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
              fontSize: subSize, color: AppTheme.textSecondary, height: 1.5),
        ),
        const SizedBox(height: 8),
        Text(
          email,
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
              fontSize: subSize,
              fontWeight: FontWeight.w700,
              color: AppTheme.accent),
        ),
        const SizedBox(height: 32),

        // Success check icon
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF4CAF50).withOpacity(0.12),
            shape: BoxShape.circle,
            border: Border.all(
                color: const Color(0xFF4CAF50).withOpacity(0.4), width: 1.5),
          ),
          child: const Icon(Icons.check_rounded,
              color: Color(0xFF4CAF50), size: 36),
        ),
        const SizedBox(height: 28),

        Text(
          "Check your inbox and follow the link to reset your password. Don't forget to check your spam folder.",
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
              fontSize: subSize - 1,
              color: AppTheme.textSecondary,
              height: 1.6),
        ),
        const SizedBox(height: 28),

        // Back to login
        GestureDetector(
          onTap: onBack,
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            child: Text('Back to Sign In',
                style: GoogleFonts.inter(
                    fontSize: subSize,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary)),
          ),
        ),
      ],
    );
  }
}
