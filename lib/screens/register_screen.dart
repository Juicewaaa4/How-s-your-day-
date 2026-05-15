import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    setState(() => _isLoading = true);
    final result = await AuthService.instance.register(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      confirmPassword: _confirmController.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result.errorMessage ?? 'Registration failed.',
            style: GoogleFonts.inter(color: Colors.white)),
        backgroundColor: const Color(0xFFE91E63),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  void _goToLogin() => Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, __, ___) => const LoginScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ));

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isTablet = size.width >= 600;
    final double hPad = isTablet ? size.width * 0.18 : 28.0;
    final double titleSize = isTablet ? 38.0 : 30.0;
    final double subSize = isTablet ? 15.0 : 13.0;
    final double fieldH = isTablet ? 64.0 : 54.0;
    final double btnH = isTablet ? 62.0 : 56.0;
    final double lg = isTablet ? 44.0 : 32.0;
    final double md = isTablet ? 20.0 : 14.0;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Back button
                    Align(
                      alignment: Alignment.centerLeft,
                      child: GestureDetector(
                        onTap: _goToLogin,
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
                    SizedBox(height: lg),

                    // Heading
                    Text('Create Account',
                        style: GoogleFonts.spaceGrotesk(
                            fontSize: titleSize,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                            height: 1.1)),
                    const SizedBox(height: 6),
                    RichText(
                      text: TextSpan(
                        style: GoogleFonts.inter(
                            fontSize: subSize, color: AppTheme.textSecondary),
                        children: const [
                          TextSpan(text: 'Join '),
                          TextSpan(
                              text: 'How\'s your day?',
                              style: TextStyle(
                                  color: AppTheme.accent,
                                  fontWeight: FontWeight.w700)),
                          TextSpan(text: ' and start coloring your story.'),
                        ],
                      ),
                    ),
                    SizedBox(height: lg),

                    // Full Name
                    const _Label('FULL NAME'),
                    const SizedBox(height: 8),
                    _Field(
                        controller: _nameController,
                        hint: 'e.g. Alex Rivera',
                        icon: Icons.person_outline_rounded,
                        fieldHeight: fieldH,
                        keyboardType: TextInputType.name),
                    SizedBox(height: md),

                    // Email
                    const _Label('EMAIL'),
                    const SizedBox(height: 8),
                    _Field(
                        controller: _emailController,
                        hint: 'your@email.com',
                        icon: Icons.mail_outline_rounded,
                        fieldHeight: fieldH,
                        keyboardType: TextInputType.emailAddress),
                    SizedBox(height: md),

                    // Password
                    const _Label('PASSWORD'),
                    const SizedBox(height: 8),
                    _Field(
                      controller: _passwordController,
                      hint: 'At least 6 characters',
                      icon: Icons.lock_outline_rounded,
                      fieldHeight: fieldH,
                      obscureText: _obscurePassword,
                      suffix: _EyeIcon(
                          isObscured: _obscurePassword,
                          onTap: () => setState(
                              () => _obscurePassword = !_obscurePassword)),
                    ),
                    SizedBox(height: md),

                    // Confirm Password
                    const _Label('CONFIRM PASSWORD'),
                    const SizedBox(height: 8),
                    _Field(
                      controller: _confirmController,
                      hint: 'Repeat your password',
                      icon: Icons.lock_outline_rounded,
                      fieldHeight: fieldH,
                      obscureText: _obscureConfirm,
                      suffix: _EyeIcon(
                          isObscured: _obscureConfirm,
                          onTap: () => setState(
                              () => _obscureConfirm = !_obscureConfirm)),
                    ),
                    SizedBox(height: lg),

                    // CTA Button
                    _GlowBtn(
                        label: 'Create Account',
                        isLoading: _isLoading,
                        height: btnH,
                        fontSize: isTablet ? 18.0 : 16.0,
                        onPressed: _handleRegister),

                    const Spacer(),

                    // Login link
                    Padding(
                      padding: const EdgeInsets.only(top: 28, bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Already have an account?  ',
                              style: GoogleFonts.inter(
                                  fontSize: subSize,
                                  color: AppTheme.textSecondary)),
                          GestureDetector(
                            onTap: _goToLogin,
                            child: Text('Sign In',
                                style: GoogleFonts.inter(
                                    fontSize: subSize,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.accent)),
                          ),
                        ],
                      ),
                    ),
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

// ── Private widgets ────────────────────────────────────────────────────────────

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Text(text,
      style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppTheme.textMuted,
          letterSpacing: 1.8));
}

class _EyeIcon extends StatelessWidget {
  final bool isObscured;
  final VoidCallback onTap;
  const _EyeIcon({required this.isObscured, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Icon(
            isObscured
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: AppTheme.textSecondary,
            size: 20),
      );
}

class _Field extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final double fieldHeight;
  final bool obscureText;
  final Widget? suffix;
  final TextInputType? keyboardType;
  const _Field(
      {required this.controller,
      required this.hint,
      required this.icon,
      required this.fieldHeight,
      this.obscureText = false,
      this.suffix,
      this.keyboardType});
  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  bool _focused = false;
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      height: widget.fieldHeight,
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: _focused ? AppTheme.accent.withOpacity(0.7) : AppTheme.border,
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
          obscureText: widget.obscureText,
          keyboardType: widget.keyboardType,
          style: GoogleFonts.inter(fontSize: 14, color: AppTheme.textPrimary),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle:
                GoogleFonts.inter(fontSize: 14, color: AppTheme.textMuted),
            prefixIcon: Icon(widget.icon,
                color: _focused ? AppTheme.accent : AppTheme.textSecondary,
                size: 20),
            suffixIcon: widget.suffix != null
                ? Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: widget.suffix)
                : null,
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          ),
        ),
      ),
    );
  }
}

class _GlowBtn extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;
  final double height;
  final double fontSize;
  const _GlowBtn(
      {required this.label,
      required this.isLoading,
      required this.onPressed,
      required this.height,
      required this.fontSize});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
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
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16))),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Colors.white))
            : Text(label,
                style: GoogleFonts.spaceGrotesk(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.5)),
      ),
    );
  }
}
