import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'stadium_theme.dart';
import 'parking_storage.dart';
import 'parking_screen.dart';
import 'navigation_screen.dart';
import 'digital_pass_screen.dart';
import 'services/api_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ParkingLocation? _savedLocation;
  bool _isAuthenticated = false;
  String _userEmail = '';
  String _userId = '';

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  // Load backend credentials & saved spot from local storage
  Future<void> _loadDashboardData() async {
    final savedSpot = await ParkingStorage.loadParkingLocation();
    final authed = ApiService.isAuthenticated();
    setState(() {
      _savedLocation = savedSpot;
      _isAuthenticated = authed;
      _userEmail = ApiService.userEmail ?? '';
      _userId = ApiService.userId ?? '';
    });
  }

  // Release parking spot
  Future<void> _clearParkingSpot() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: StadiumTheme.lightCard,
          shape: RoundedRectangleBorder(borderRadius: StadiumTheme.cardRadius),
          title: Text(
            'Release Parking Spot?',
            style: StadiumTheme.headline(context).copyWith(fontSize: 20),
          ),
          content: Text(
            'Are you sure you want to clear your saved stadium parking spot? This action is irreversible.',
            style: StadiumTheme.bodyMedium(context),
          ),
          actions: [
            TextButton(
              child: const Text('Cancel', style: TextStyle(color: Colors.black54)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                Navigator.of(context).pop();
                await ParkingStorage.clearParkingLocation();
                await _loadDashboardData();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Parking spot released successfully'),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                }
              },
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Elegant layout top-right court highlight circle
          Positioned(
            top: -150,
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
                    StadiumTheme.accentOrange.withOpacity(0.05),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Premium Stadium Header App Bar
                SliverAppBar(
                  pinned: true,
                  elevation: 0,
                  backgroundColor: StadiumTheme.lightBg,
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: StadiumTheme.primaryGreen.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.sports_soccer_rounded,
                          color: StadiumTheme.primaryGreen,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'WEMBLEY SMART HUB',
                        style: StadiumTheme.headline(context).copyWith(fontSize: 16, letterSpacing: 0.5),
                      ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.settings_outlined, color: StadiumTheme.lightTextPrimary),
                      onPressed: () {},
                    ),
                  ],
                ),

                SliverPadding(
                  padding: const EdgeInsets.all(20.0),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Welcome title
                      Text(
                        'Welcome to the Game!',
                        style: StadiumTheme.headline(context).copyWith(fontSize: 26),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage your stadium pass and navigation in real-time.',
                        style: StadiumTheme.bodyMedium(context),
                      ),
                      const SizedBox(height: 20),

                      // 1. Live Match Status Hero Card
                      _buildLiveMatchCard(context),
                      const SizedBox(height: 20),

                      // 2. Stadium Digital Pass Activation Tile
                      _buildDigitalPassTile(context),
                      const SizedBox(height: 24),

                      Text(
                        'VEHICLE SERVICES',
                        style: StadiumTheme.caption(context).copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Grid-like list of actions
                      _buildParkingDashboardCard(context),
                      const SizedBox(height: 16),
                      _buildNavigationDashboardCard(context),
                      const SizedBox(height: 30),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Live Match Banner Card ---
  Widget _buildLiveMatchCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StadiumTheme.lightCard,
        borderRadius: StadiumTheme.cardRadius,
        boxShadow: StadiumTheme.softShadow(context),
        border: Border.all(color: StadiumTheme.lightBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'LIVE MATCH',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Gate C Recomm.',
                style: StadiumTheme.caption(context).copyWith(color: StadiumTheme.accentOrange, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Wembley Cup Final',
                      style: StadiumTheme.subheadline(context).copyWith(color: StadiumTheme.lightTextPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kickoff at 19:45 • London',
                      style: StadiumTheme.caption(context),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.confirmation_num_outlined, color: StadiumTheme.primaryGreen, size: 28),
            ],
          ),
        ],
      ),
    );
  }

  // --- Stadium Pass Ticket Tile ---
  Widget _buildDigitalPassTile(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: StadiumTheme.lightCard,
        borderRadius: StadiumTheme.cardRadius,
        border: Border.all(
          color: _isAuthenticated ? StadiumTheme.primaryGreen.withOpacity(0.3) : StadiumTheme.lightBorder,
          width: 1,
        ),
        boxShadow: StadiumTheme.softShadow(context),
      ),
      child: ClipRRect(
        borderRadius: StadiumTheme.cardRadius,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 6,
                color: _isAuthenticated ? StadiumTheme.primaryGreen : StadiumTheme.accentOrange,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18.0),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (_isAuthenticated ? StadiumTheme.primaryGreen : StadiumTheme.accentOrange).withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isAuthenticated ? Icons.verified_user_rounded : Icons.vpn_key_rounded,
                      color: _isAuthenticated ? StadiumTheme.primaryGreen : StadiumTheme.accentOrange,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isAuthenticated ? 'DIGITAL STADIUM PASS ACTIVE' : 'ACTIVATE DIGITAL PASS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: _isAuthenticated ? StadiumTheme.primaryGreenDark : StadiumTheme.accentOrangeDark,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isAuthenticated ? _userEmail : 'Unlock backups & cloud parking sync',
                          style: StadiumTheme.bodyBold(context),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (_isAuthenticated) ...[
                          const SizedBox(height: 2),
                          Text(
                            'ID: ${_userId.length > 15 ? _userId.substring(0, 15) + "..." : _userId}',
                            style: StadiumTheme.caption(context).copyWith(fontSize: 10),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const DigitalPassScreen()),
                      );
                      _loadDashboardData();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: StadiumTheme.lightBg,
                      foregroundColor: StadiumTheme.lightTextPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: const BorderSide(color: StadiumTheme.lightBorder, width: 1.5),
                      ),
                    ),
                    child: Text(
                      _isAuthenticated ? 'Manage' : 'Activate',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Parking Spot Card ---
  Widget _buildParkingDashboardCard(BuildContext context) {
    final isSaved = _savedLocation != null;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StadiumTheme.lightCard,
        borderRadius: StadiumTheme.cardRadius,
        border: Border.all(color: StadiumTheme.lightBorder, width: 1),
        boxShadow: StadiumTheme.softShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.local_parking_rounded, color: StadiumTheme.accentOrange, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Parking Location',
                    style: StadiumTheme.subheadline(context).copyWith(color: StadiumTheme.lightTextPrimary),
                  ),
                ],
              ),
              if (isSaved)
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent, size: 18),
                  onPressed: _clearParkingSpot,
                ),
            ],
          ),
          const Divider(height: 20, thickness: 1),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSaved ? _savedLocation!.zone : 'No Spot Saved',
                      style: StadiumTheme.headline(context).copyWith(
                        fontSize: 18,
                        color: isSaved ? StadiumTheme.primaryGreenDark : StadiumTheme.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isSaved 
                          ? 'Saved on ${_savedLocation!.timestamp.hour}:${_savedLocation!.timestamp.minute.toString().padLeft(2, "0")}'
                          : 'Save current spot details to avoid getting lost.',
                      style: StadiumTheme.caption(context),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ParkingScreen()),
                  );
                  _loadDashboardData();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: StadiumTheme.accentOrange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 2,
                ),
                child: Text(isSaved ? 'Configure' : 'Secure Spot'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Find Vehicle Card ---
  Widget _buildNavigationDashboardCard(BuildContext context) {
    final isSaved = _savedLocation != null;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isSaved ? StadiumTheme.lightCard : StadiumTheme.lightCard.withOpacity(0.5),
        borderRadius: StadiumTheme.cardRadius,
        border: Border.all(color: StadiumTheme.lightBorder, width: 1),
        boxShadow: isSaved ? StadiumTheme.softShadow(context) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.navigation_rounded, 
                color: isSaved ? StadiumTheme.primaryGreen : StadiumTheme.lightTextSecondary, 
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Walking Navigator',
                style: StadiumTheme.subheadline(context).copyWith(
                  color: isSaved ? StadiumTheme.lightTextPrimary : StadiumTheme.lightTextSecondary,
                ),
              ),
            ],
          ),
          const Divider(height: 20, thickness: 1),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSaved ? 'Compass HUD Ready' : 'Navigator Locked',
                      style: StadiumTheme.headline(context).copyWith(
                        fontSize: 18,
                        color: isSaved ? StadiumTheme.lightTextPrimary : StadiumTheme.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isSaved 
                          ? 'Generate arced walk guides inside Wembley Arena.'
                          : 'Save spot coordinates on the hub first.',
                      style: StadiumTheme.caption(context),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: isSaved
                    ? () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const NavigationScreen()),
                        );
                        _loadDashboardData();
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: StadiumTheme.primaryGreen,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.withOpacity(0.12),
                  disabledForegroundColor: Colors.grey,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: isSaved ? 2 : 0,
                ),
                child: const Text('Start Walk'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
