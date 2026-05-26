import 'package:flutter/material.dart';
import 'stadium_theme.dart';
import 'services/api_service.dart';
import 'widgets/stadium_button.dart';
import 'home_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final TextEditingController _emailController = TextEditingController();
  bool _isAuthenticating = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  // Handle seat email token authentication
  Future<void> _handleSignIn() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showErrorSnackBar('Please enter a valid seat ticket email.');
      return;
    }

    setState(() {
      _isAuthenticating = true;
    });

    // Attempt login, fallback to register if email is new to the backend DB
    bool success = await ApiService.login(email);
    if (!success) {
      success = await ApiService.register(email);
    }

    setState(() {
      _isAuthenticating = false;
    });

    if (success) {
      _emailController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.verified_user_rounded, color: Colors.white, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('DIGITAL PASS ACTIVATED', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
                      Text('Synced credentials for $email', style: const TextStyle(fontSize: 12, color: Colors.white70)),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: StadiumTheme.primaryGreenDark,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        );
        // Navigate and replace with HomeScreen dashboard
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } else {
      _showErrorSnackBar('Connection failed. Activate offline guest mode below if server is currently unreachable.');
    }
  }

  // Fallback to offline mode for quick access/guest testing
  void _handleGuestMode() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Entering Stadium Guest Mode (Offline Cache enabled).'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Dynamic court gradient backdrop circles
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    StadiumTheme.primaryGreen.withOpacity(0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -150,
            left: -100,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    StadiumTheme.accentOrange.withOpacity(0.06),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 36.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 40),

                  // Modern athletic stadium logo emblem
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: StadiumTheme.primaryGreen.withOpacity(0.08),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: StadiumTheme.primaryGreen.withOpacity(0.2),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.sports_soccer_rounded,
                        color: StadiumTheme.primaryGreen,
                        size: 48,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),

                  Text(
                    'WEMBLEY SMART PASS',
                    style: StadiumTheme.headline(context).copyWith(
                      fontSize: 26, 
                      letterSpacing: -0.5,
                      fontWeight: FontWeight.w900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Enter your seat ticket email below to activate your premium stadium pass, enabling automated GPS backups and cloud synchronization.',
                    style: StadiumTheme.bodyMedium(context).copyWith(
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),

                  // Ticket Details Form Card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: StadiumTheme.lightCard,
                      borderRadius: StadiumTheme.cardRadius,
                      border: Border.all(color: StadiumTheme.lightBorder, width: 1.5),
                      boxShadow: StadiumTheme.softShadow(context),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.confirmation_num_outlined, color: StadiumTheme.accentOrange, size: 20),
                            const SizedBox(width: 10),
                            Text(
                              'DIGITAL PASS IDENTIFIER',
                              style: StadiumTheme.caption(context).copyWith(
                                fontWeight: FontWeight.bold,
                                color: StadiumTheme.accentOrangeDark,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          style: StadiumTheme.bodyBold(context),
                          decoration: InputDecoration(
                            hintText: 'Enter seat ticket email (e.g. fan@example.com)',
                            hintStyle: StadiumTheme.caption(context),
                            prefixIcon: const Icon(Icons.alternate_email_rounded, size: 18),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            filled: true,
                            fillColor: StadiumTheme.lightBg,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: StadiumTheme.lightBorder),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: StadiumTheme.primaryGreen, width: 1.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        StadiumButton(
                          label: 'Activate Stadium Pass',
                          icon: Icons.qr_code_scanner_rounded,
                          isLoading: _isAuthenticating,
                          onPressed: _handleSignIn,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Guest/Offline Mode link option
                  Center(
                    child: TextButton.icon(
                      onPressed: _handleGuestMode,
                      icon: const Icon(Icons.offline_pin_outlined, size: 18),
                      label: const Text(
                        'Continue as Guest (Offline Mode)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: StadiumTheme.lightTextSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
