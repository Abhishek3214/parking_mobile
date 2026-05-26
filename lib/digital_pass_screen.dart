import 'package:flutter/material.dart';
import 'stadium_theme.dart';
import 'services/api_service.dart';
import 'widgets/stadium_button.dart';
import 'sign_in_screen.dart';

class DigitalPassScreen extends StatefulWidget {
  const DigitalPassScreen({super.key});

  @override
  State<DigitalPassScreen> createState() => _DigitalPassScreenState();
}

class _DigitalPassScreenState extends State<DigitalPassScreen> {
  final TextEditingController _emailController = TextEditingController();
  bool _isAuthenticating = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  // Verification flow
  Future<void> _handleAuth() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showErrorSnackBar('Please enter a valid seat ticket email.');
      return;
    }

    setState(() {
      _isAuthenticating = true;
    });

    // Attempt login, fallback to register if new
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
                      Text('Successfully synced credentials for $email', style: const TextStyle(fontSize: 12, color: Colors.white70)),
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
        Navigator.pop(context); // Go back to Home dashboard with active state
      }
    } else {
      _showErrorSnackBar('Failed to connect to backend server. Operating in Offline/Cached Mode.');
    }
  }

  // Revoke credentials
  Future<void> _handleRevoke() async {
    await ApiService.logout();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Digital Stadium Pass revoked successfully'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      // Navigate back to SignInScreen and remove all other routes
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const SignInScreen()),
        (route) => false,
      );
    }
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
    final isAuthenticated = ApiService.isAuthenticated();

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: Colors.black.withOpacity(0.05),
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: StadiumTheme.lightTextPrimary),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const Text('Activate Stadium Pass'),
      ),
      body: Stack(
        children: [
          // Background subtle design circles
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: StadiumTheme.primaryGreen.withOpacity(0.04),
              ),
            ),
          ),
          
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  // Stadium Pass Header info
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: StadiumTheme.primaryGreen.withOpacity(0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.confirmation_num_rounded,
                        color: StadiumTheme.primaryGreen,
                        size: 40,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isAuthenticated ? 'Your Pass is Active!' : 'Secure Your Ticket Sync',
                    style: StadiumTheme.headline(context).copyWith(fontSize: 22),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAuthenticated
                        ? 'Your seat pass is securely linked. All coordinates are backed up to the live stadium database.'
                        : 'Connect your seat registration email to backup coordinates and sync parking records to the cloud database.',
                    style: StadiumTheme.bodyMedium(context),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),

                  // Ticket Stub container
                  if (!isAuthenticated)
                    _buildInactiveTicket(context)
                  else
                    _buildActiveTicket(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Inactive Ticket stub UI ---
  Widget _buildInactiveTicket(BuildContext context) {
    return Container(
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
              const Icon(Icons.mail_outline_rounded, color: StadiumTheme.accentOrange, size: 20),
              const SizedBox(width: 10),
              Text(
                'TICKET SEAT EMAIL',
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
          const SizedBox(height: 20),
          StadiumButton(
            label: 'Verify & Activate Pass',
            icon: Icons.qr_code_scanner_rounded,
            isLoading: _isAuthenticating,
            onPressed: _handleAuth,
          ),
        ],
      ),
    );
  }

  // --- Active Ticket stub UI ---
  Widget _buildActiveTicket(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: StadiumTheme.lightCard,
        borderRadius: StadiumTheme.cardRadius,
        border: Border.all(color: StadiumTheme.primaryGreen.withOpacity(0.3), width: 1.5),
        boxShadow: StadiumTheme.softShadow(context),
      ),
      child: Column(
        children: [
          // Header stub
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            color: StadiumTheme.primaryGreen.withOpacity(0.08),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: StadiumTheme.primaryGreen, size: 18),
                const SizedBox(width: 8),
                Text(
                  'STADIUM DIGITAL PASS VERIFIED',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: StadiumTheme.primaryGreenDark,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          
          // Body stub details
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('VERIFIED USER', style: StadiumTheme.caption(context)),
                        const SizedBox(height: 4),
                        Text(
                          ApiService.userEmail ?? '',
                          style: StadiumTheme.bodyBold(context).copyWith(fontSize: 16),
                        ),
                      ],
                    ),
                    const Icon(Icons.confirmation_num_rounded, color: StadiumTheme.primaryGreen, size: 36),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(height: 1, thickness: 1),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PASS HOLDER ID', style: StadiumTheme.caption(context)),
                        const SizedBox(height: 4),
                        Text(
                          ApiService.userId ?? '',
                          style: StadiumTheme.bodyBold(context).copyWith(fontSize: 12, fontFamily: 'monospace'),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                
                // Revoke seat pass button
                OutlinedButton.icon(
                  onPressed: _handleRevoke,
                  icon: const Icon(Icons.power_settings_new_rounded),
                  label: const Text('Revoke Digital Pass', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: StadiumTheme.buttonRadius),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
