import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../treasurer/shell.dart';
import '../treasurer/theme.dart';
import '../widgets/portal_widgets.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Form controllers and state
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  String _cleanRpcError(Object error, String fallback) {
    final raw = error.toString();
    if (error is PostgrestException && error.message.isNotEmpty) {
      return error.message;
    }
    const marker = 'message: ';
    final idx = raw.indexOf(marker);
    if (idx != -1) {
      final after = raw.substring(idx + marker.length);
      final endIdx = after.indexOf(', code:');
      return (endIdx != -1 ? after.substring(0, endIdx) : after).trim();
    }
    return fallback;
  }

  Widget _dialogPasswordField({
    required TextEditingController controller,
    required String labelText,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
    String? hintText,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      decoration: standardInputDecoration(
        labelText: labelText,
        hintText: hintText,
        suffixIcon: IconButton(
          tooltip: obscureText ? 'Show password' : 'Hide password',
          onPressed: onToggleVisibility,
          icon: Icon(
            obscureText
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: const Color(0xFF4B5563),
            size: 20,
          ),
        ),
      ),
    );
  }

  // Handle official login via Supabase PostgreSQL RPC (pgcrypto bcrypt)
  Future<void> _login() async {
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Please enter both your email and password.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;
      final res = await supabase.rpc(
        'authenticate_official',
        params: {
          'p_email': email,
          'p_password': password,
        },
      );

      Map<String, dynamic>? row;
      if (res is List && res.isNotEmpty) {
        row = Map<String, dynamic>.from(res.first as Map);
      } else if (res is Map) {
        row = Map<String, dynamic>.from(res);
      }

      if (row == null) {
        throw Exception('Invalid email or password.');
      }

      if (row['is_active'] != true) {
        throw Exception('This account has been deactivated.');
      }

      final userId = (row['id'] ?? '').toString();
      final fullName = (row['full_name'] ?? 'Official').toString();
      final position = (row['position'] ?? '').toString();
      final role = (row['role'] ?? 'official').toString();
      final accountEmail = (row['email'] ?? email).toString();
      var mustChangePassword = row['must_change_password'] == true;

      if (userId.isEmpty) {
        throw Exception('Unable to verify official account.');
      }

      if (!mounted) return;

      // If flagged for mandatory password change (e.g., temporary password issued),
      // prompt before entering the portal.
      if (mustChangePassword) {
        setState(() => _isLoading = false);
        final changed = await _showForceChangePasswordDialog(
          userId: userId,
          currentPassword: password,
        );
        if (!changed || !mounted) return;
        mustChangePassword = false;
      }

      final lowerPos = position.toLowerCase();
      final isTreasurer =
          role != 'super_admin' && lowerPos.contains('treasurer');

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => isTreasurer
              ? Theme(
                  data: buildTheme(),
                  child: AppShell(
                    userId: userId,
                    userEmail: accountEmail,
                    userRole: role,
                    fullName: fullName,
                    position: position,
                  ),
                )
              : HomeScreen(
                  userId: userId,
                  userEmail: accountEmail,
                  userRole: role,
                  fullName: fullName,
                  position: position,
                  mustChangePassword: mustChangePassword,
                ),
        ),
      );
    } catch (e) {
      _showMessage(
        _cleanRpcError(
          e,
          'Unable to log in. Please verify your account details.',
        ),
      );
    } finally {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Prompt official to set a new password when must_change_password is true
  Future<bool> _showForceChangePasswordDialog({
    required String userId,
    required String currentPassword,
  }) async {
    final newPwdCtrl = TextEditingController();
    final confirmPwdCtrl = TextEditingController();
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool saving = false;
    bool completed = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => StandardFormDialog(
          title: 'Set New Password',
          saveLabel: 'Update Password',
          cancelLabel: 'Log Out',
          saving: saving,
          maxWidth: 440,
          helperText:
              'A temporary password was issued for your account. Set a new password (at least 6 characters) to continue.',
          fields: [
            _dialogPasswordField(
              controller: newPwdCtrl,
              labelText: 'New Password *',
              hintText: 'At least 6 characters',
              obscureText: obscureNew,
              onToggleVisibility: () =>
                  setDialogState(() => obscureNew = !obscureNew),
            ),
            _dialogPasswordField(
              controller: confirmPwdCtrl,
              labelText: 'Confirm New Password *',
              obscureText: obscureConfirm,
              onToggleVisibility: () =>
                  setDialogState(() => obscureConfirm = !obscureConfirm),
            ),
          ],
          onSave: () async {
            final newPwd = newPwdCtrl.text;
            final confirmPwd = confirmPwdCtrl.text;

            if (newPwd.length < 6) {
              _showMessage('New password must be at least 6 characters.');
              return;
            }
            if (newPwd != confirmPwd) {
              _showMessage('Passwords do not match.');
              return;
            }

            setDialogState(() => saving = true);
            try {
              await Supabase.instance.client.rpc(
                'change_own_password',
                params: {
                  'p_user_id': userId,
                  'p_current_password': currentPassword,
                  'p_new_password': newPwd,
                },
              );
              completed = true;
              if (ctx.mounted) Navigator.pop(ctx);
              _showMessage('Password updated. Welcome to the portal.');
            } catch (e) {
              setDialogState(() => saving = false);
              _showMessage(
                _cleanRpcError(e, 'Could not update password.'),
              );
            }
          },
        ),
      ),
    );

    newPwdCtrl.dispose();
    confirmPwdCtrl.dispose();
    return completed;
  }

  // Show Forgot Password request dialog using StandardFormDialog
  void _showForgotPasswordDialog() {
    final resetEmailCtrl = TextEditingController(
      text: _emailController.text.trim(),
    );
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => StandardFormDialog(
          title: 'Forgot Password',
          saveLabel: 'Request Reset',
          cancelLabel: 'Cancel',
          saving: saving,
          maxWidth: 440,
          helperText:
              'Enter your official portal email (e.g., username@pob2b.local). This notifies Super Admin or Punong Barangay to issue a temporary password.',
          fields: [
            TextField(
              controller: resetEmailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: standardInputDecoration(
                labelText: 'Official Account Email *',
                hintText: 'e.g., secretary@pob2b.local',
              ),
            ),
          ],
          onSave: () async {
            final targetEmail = resetEmailCtrl.text.trim().toLowerCase();
            if (targetEmail.isEmpty) {
              _showMessage('Please enter your official account email.');
              return;
            }

            setDialogState(() => saving = true);
            try {
              await Supabase.instance.client.rpc(
                'request_password_reset',
                params: {'p_email': targetEmail},
              );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              _showMessage(
                'Password reset request sent to Super Admin / Punong Barangay.',
              );
            } catch (e) {
              setDialogState(() => saving = false);
              _showMessage(
                _cleanRpcError(e, 'Unable to submit password reset request.'),
              );
            }
          },
        ),
      ),
    ).whenComplete(() {
      resetEmailCtrl.dispose();
    });
  }

  // Helper to show feedback snackbar
  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Main Figma-matched login layout
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. Diagonal gradient ribbon matching the exact Figma color flow
          Positioned.fill(
            child: CustomPaint(
              painter: _MeshBackgroundPainter(),
            ),
          ),

          // 2. Subtle 45-degree diagonal scanline texture overlay
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _DiagonalStripesPainter(),
              ),
            ),
          ),

          // 3. Centered login form content
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Circular Barangay Logo (195x195)
                    Container(
                      width: 195,
                      height: 195,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.24),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/pob2blogo.png',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              color: Colors.white,
                              alignment: Alignment.center,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.account_balance,
                                    size: 56,
                                    color: Color(0xFF0A4B88),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'POBLACION II-B',
                                    style: GoogleFonts.alexandria(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF0A4B88),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // "Welcome Back!" Heading
                    Text(
                      'Welcome Back!',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.alexandria(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Email Pill Input Field
                    _buildPillTextField(
                      controller: _emailController,
                      hintText: 'Email',
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 14),

                    // Password Pill Input Field
                    _buildPillTextField(
                      controller: _passwordController,
                      hintText: 'Password',
                      obscureText: _obscurePassword,
                      onSubmitted: (_) => _login(),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: Colors.white.withValues(alpha: 0.75),
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Right-aligned Forgot Password Link
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: GestureDetector(
                          onTap: _showForgotPasswordDialog,
                          child: Text(
                            'Forgot Password',
                            style: GoogleFonts.alexandria(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Compact Black Pill Login Button
                    SizedBox(
                      width: 190,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _login,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.black54,
                          elevation: 2,
                          shape: const StadiumBorder(),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Log in',
                                style: GoogleFonts.alexandria(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Reusable translucent frosted-white pill text field
  Widget _buildPillTextField({
    required TextEditingController controller,
    required String hintText,
    bool obscureText = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
    ValueChanged<String>? onSubmitted,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      onSubmitted: onSubmitted,
      style: GoogleFonts.alexandria(
        color: Colors.white,
        fontSize: 15,
        fontWeight: FontWeight.w400,
      ),
      cursorColor: Colors.white,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: GoogleFonts.alexandria(
          color: Colors.white.withValues(alpha: 0.65),
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.32),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 24,
          vertical: 16,
        ),
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.7),
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

// Background painter matching the exact diagonal emerald ribbon and darker corners in Figma
class _MeshBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Layer 1: Primary diagonal sweep from top-right navy through the emerald band to bottom-left teal
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment(0.75, -1.0),
        end: Alignment(-0.75, 1.0),
        colors: [
          Color(0xFF011359), // Deep royal navy (top-right)
          Color(0xFF06327C), // Rich sapphire blue
          Color(0xFF10787D), // Teal transition above the green band
          Color(0xFF25C26E), // Vibrant emerald ribbon flowing through lower-center
          Color(0xFF137C75), // Darker teal-slate toward bottom-left edge
        ],
        stops: [0.0, 0.36, 0.56, 0.76, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    // Layer 2: Soft cerulean/ocean blue highlight in the top-left corner
    final topLeftBlue = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-1.0, -1.0),
        radius: 1.05,
        colors: [
          const Color(0xFF1576B3).withValues(alpha: 0.85),
          const Color(0xFF0C588C).withValues(alpha: 0.45),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, topLeftBlue);

    // Layer 3: Continuous emerald glow extending along the bottom-center to bottom-right ribbon
    final emeraldRibbon = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.15, 0.92),
        radius: 0.95,
        colors: [
          const Color(0xFF28CC72).withValues(alpha: 0.78),
          const Color(0xFF1EB56B).withValues(alpha: 0.42),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, emeraldRibbon);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Custom painter for the subtle 45-degree diagonal lines across the background
class _DiagonalStripesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: 0.08)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    const double spacing = 6.0;
    final double maxDimension = size.width + size.height;

    for (double i = -size.height; i < maxDimension; i += spacing) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i + size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}