import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'home_screen.dart';
import '../treasurer/shell.dart';
import '../treasurer/theme.dart';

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

  // Handle official login via Supabase Auth
  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Please enter both your email and password.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final supabase = Supabase.instance.client;

      // Authenticate credentials
      final authResponse = await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final userId = authResponse.user?.id;
      if (userId == null) throw Exception('Login failed.');

      // Fetch official profile and role
      final profile = await supabase
          .from('official_profiles')
          .select('full_name, position, is_active')
          .eq('id', userId)
          .single();

      if (profile['is_active'] != true) {
        await supabase.auth.signOut();
        throw Exception('This account has been deactivated.');
      }

      if (!mounted) return;

      final position = (profile['position'] ?? '').toString().toLowerCase();
      final isTreasurer = position.contains('treasurer');

      // Navigate to Treasurer Portal or Main Admin Portal
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => isTreasurer
              ? Theme(
                  data: buildTheme(),
                  child: const AppShell(),
                )
              : HomeScreen(
                  fullName: profile['full_name'],
                  position: profile['position'],
                ),
        ),
      );
    } on AuthException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      _showMessage('Unable to log in. Please verify your account details.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Show Forgot Password instruction dialog
  void _showForgotPasswordDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Forgot Password',
          style: GoogleFonts.alexandria(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Please contact the Barangay Captain or System Administrator to reset your official portal password.',
          style: GoogleFonts.alexandria(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Got it',
              style: GoogleFonts.alexandria(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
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