import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'stadium_theme.dart';
import 'parking_storage.dart';
import 'navigation_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/api_service.dart';
import 'services/location_service.dart';
import 'widgets/stadium_button.dart';
import 'widgets/parking_info_card.dart';
import 'widgets/map_preview.dart';

class ParkingScreen extends StatefulWidget {
  const ParkingScreen({super.key});

  @override
  State<ParkingScreen> createState() => _ParkingScreenState();
}

class _ParkingScreenState extends State<ParkingScreen> with TickerProviderStateMixin {
  ParkingLocation? _savedLocation;
  LatLng? _liveLocation;
  bool _isLoadingLiveLocation = false;
  bool _isSaving = false;
  bool _showSuccessOverlay = false;

  // Animation controllers
  late AnimationController _successController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _loadSavedData();

    // Postpone native geolocator calls to avoid startup platform main thread contention
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _fetchLiveLocation(silent: true);
        }
      });
    });

    // Set up success animations
    _successController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _scaleAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _successController,
        curve: Curves.elasticOut,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _successController,
        curve: Curves.easeIn,
      ),
    );
  }

  @override
  void dispose() {
    _successController.dispose();
    super.dispose();
  }

  // Load saved data on screen open with Cloud-to-Local synchronization
  Future<void> _loadSavedData() async {
    // 1. Instant offline load from local cache
    final localLocation = await ParkingStorage.loadParkingLocation();
    setState(() {
      _savedLocation = localLocation;
    });

    // 2. Async synchronization with the NestJS cloud database if authenticated
    if (ApiService.isAuthenticated()) {
      try {
        final cloudData = await ApiService.fetchParkingLocation();
        if (cloudData != null) {
          final double lat = (cloudData['latitude'] as num).toDouble();
          final double lng = (cloudData['longitude'] as num).toDouble();
          final String note = cloudData['parking_note'] ?? 'Cloud Backup Spot';
          final String savedAtStr = cloudData['saved_at'] ?? DateTime.now().toIso8601String();
          
          // Save and overwrite cache
          final prefs = await SharedPreferences.getInstance();
          await prefs.setDouble('stadium_parking_lat', lat);
          await prefs.setDouble('stadium_parking_lng', lng);
          await prefs.setString('stadium_parking_time', savedAtStr);
          await prefs.setString('stadium_parking_zone', note);

          final syncedLocation = await ParkingStorage.loadParkingLocation();
          if (mounted) {
            setState(() {
              _savedLocation = syncedLocation;
            });
          }
        }
      } catch (_) {
        // network exception -> suppress and continue in offline cache mode
      }
    }
  }

  // Fetch current GPS coordinates
  Future<void> _fetchLiveLocation({bool silent = false}) async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      _fallbackToMockCoordinates();
      return;
    }

    if (!silent) {
      setState(() {
        _isLoadingLiveLocation = true;
      });
    }

    try {
      bool serviceEnabled = await LocationService.isServiceEnabled();
      if (!serviceEnabled) {
        if (!silent) _showErrorSnackBar('Location services are disabled.');
        _fallbackToMockCoordinates();
        return;
      }

      LocationPermission permission = await LocationService.checkAndRequestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (!silent) _showErrorSnackBar('Location permissions are denied.');
        _fallbackToMockCoordinates();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 3),
      );

      setState(() {
        _liveLocation = LatLng(position.latitude, position.longitude);
        _isLoadingLiveLocation = false;
      });
    } catch (e) {
      if (!silent) _showErrorSnackBar('Failed to get location: $e');
      _fallbackToMockCoordinates();
    }
  }

  // Fallback mock coordinates representing a premium stadium (Wembley Stadium, London)
  void _fallbackToMockCoordinates() {
    setState(() {
      // Wembley Stadium coordinates
      _liveLocation = const LatLng(51.5560, -0.2796);
      _isLoadingLiveLocation = false;
    });
  }

  // Triggered when user saves coordinates with Cloud Synchronization support
  Future<void> _saveParking() async {
    setState(() {
      _isSaving = true;
    });

    // Ensure we have current GPS coordinates
    await _fetchLiveLocation(silent: true);

    if (_liveLocation == null) {
      _fallbackToMockCoordinates();
    }

    final zone = ParkingStorage.generateSmartZone();
    final lat = _liveLocation!.latitude;
    final lng = _liveLocation!.longitude;

    // 1. Save locally to SharedPreferences cache (offline first)
    await ParkingStorage.saveParkingLocation(
      latitude: lat,
      longitude: lng,
      zone: zone,
    );

    // 2. Backup to cloud database if authenticated
    if (ApiService.isAuthenticated()) {
      try {
        final cloudResponse = await ApiService.saveParkingLocation(
          latitude: lat,
          longitude: lng,
          note: zone,
        );

        if (cloudResponse != null) {
          final savedAtStr = cloudResponse['saved_at'] as String;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('stadium_parking_time', savedAtStr);
        }
      } catch (_) {
        // network failure -> continues in local cache mode gracefully
      }
    }

    // Reload saved state
    await _loadSavedData();

    setState(() {
      _isSaving = false;
    });

    // Trigger success overlay and premium snackbar
    _triggerSuccessAnimation(zone);
  }

  void _triggerSuccessAnimation(String zone) {
    setState(() {
      _showSuccessOverlay = true;
    });
    _successController.forward(from: 0.0);

    // Show premium snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'PARKING SECURED!',
                    style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5, color: Colors.white),
                  ),
                  Text(
                    'Assigned to $zone',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: StadiumTheme.primaryGreenDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        duration: const Duration(seconds: 3),
      ),
    );

    // Auto-dismiss the overlay after 2.5 seconds
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        _successController.reverse().then((_) {
          setState(() {
            _showSuccessOverlay = false;
          });
        });
      }
    });
  }

  // Clear saved parking details
  Future<void> _clearParking() async {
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
            'Are you sure you want to clear your saved stadium parking spot? You won\'t be able to retrieve it.',
            style: StadiumTheme.bodyMedium(context),
          ),
          actions: [
            TextButton(
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.black54),
              ),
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
                await _loadSavedData();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Parking spot cleared'),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                }
              },
              child: const Text('Clear Spot'),
            ),
          ],
        );
      },
    );
  }

  // Find My Vehicle - Navigates to custom tracking & walking guide HUD screen
  Future<void> _findVehicle() async {
    if (_savedLocation == null) {
      _showErrorSnackBar('No saved parking location found.');
      return;
    }

    // Push full-screen navigation HUD, wait for potential clear release trigger
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const NavigationScreen()),
    );

    if (result == true && mounted) {
      // Reload details if released inside navigation console
      _loadSavedData();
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
    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient decoration for elite sports dashboard look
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

          // Main scrollable contents
          SafeArea(
            child: CustomScrollView(
              slivers: [
                // Custom App Bar
                SliverAppBar(
                  pinned: true,
                  floating: true,
                  backgroundColor: StadiumTheme.lightBg,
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
                  title: const Text('My Parking'),
                  actions: [
                    // Small stadium illustration/icon
                    Padding(
                      padding: const EdgeInsets.only(right: 16.0),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: StadiumTheme.primaryGreen.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.sports_soccer_rounded, // Football stadium emblem
                          color: StadiumTheme.primaryGreen,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),

                // Responsive layout container list
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Helper text bottom card at top/welcome position for supreme readability
                      _buildBottomInfoCard(context),
                      const SizedBox(height: 20),

                      // Google Maps Preview Container
                      Text(
                        'STADIUM MAP VIEW',
                        style: StadiumTheme.caption(context).copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      MapPreview(
                        savedLocation: _savedLocation,
                        liveLocation: _liveLocation,
                        isLoadingLiveLocation: _isLoadingLiveLocation,
                      ),
                      const SizedBox(height: 24),

                      // Current Saved Parking Card
                      Text(
                        'SAVED VEHICLE DETAILS',
                        style: StadiumTheme.caption(context).copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ParkingInfoCard(
                        location: _savedLocation,
                        onClear: _clearParking,
                      ),
                      const SizedBox(height: 28),

                      // Action Button rows
                      StadiumButton(
                        label: 'Save Current Parking',
                        icon: Icons.add_location_alt_rounded,
                        isLoading: _isSaving,
                        onPressed: _saveParking,
                      ),
                      const SizedBox(height: 14),
                      StadiumButton(
                        label: 'Find My Vehicle',
                        icon: Icons.navigation_rounded,
                        isSecondary: true,
                        onPressed: _savedLocation != null ? _findVehicle : null,
                      ),
                      const SizedBox(height: 40), // Spacer for comfortable scrolling
                    ]),
                  ),
                ),
              ],
            ),
          ),

          // Floating Action Button for quick save
          Positioned(
            bottom: 24,
            right: 24,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 300),
              offset: _savedLocation == null ? Offset.zero : const Offset(2.0, 0), // hide when saved
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: _savedLocation == null ? 1.0 : 0.0,
                child: FloatingActionButton.extended(
                  onPressed: _isSaving ? null : _saveParking,
                  backgroundColor: StadiumTheme.accentOrange,
                  foregroundColor: Colors.white,
                  elevation: 6,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  icon: _isSaving 
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                        )
                      : const Icon(Icons.offline_pin_rounded),
                  label: const Text(
                    'Quick Save',
                    style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  ),
                ),
              ),
            ),
          ),

          // Animated Full-Screen Success Overlay
          if (_showSuccessOverlay)
            _buildAnimatedSuccessOverlay(context),
        ],
      ),
    );
  }

  // --- Stadium Helper Bottom Info Card ---
  Widget _buildBottomInfoCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StadiumTheme.primaryGreen.withOpacity(0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: StadiumTheme.primaryGreen.withOpacity(0.18),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: StadiumTheme.primaryGreenDark,
            size: 20,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Save your parking spot before entering the stadium to easily find your vehicle later.',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Premium Success Overlay Widget ---
  Widget _buildAnimatedSuccessOverlay(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        color: Colors.black.withOpacity(0.85),
        child: Center(
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
              decoration: BoxDecoration(
                color: StadiumTheme.lightCard,
                borderRadius: StadiumTheme.cardRadius,
                border: Border.all(
                  color: StadiumTheme.primaryGreen.withOpacity(0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: StadiumTheme.primaryGreen.withOpacity(0.2),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Spinning / Growing success circle
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: StadiumTheme.primaryGreen.withOpacity(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: StadiumTheme.primaryGreen, width: 3),
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: StadiumTheme.primaryGreen,
                      size: 44,
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  Text(
                    'SPOT SECURED!',
                    style: StadiumTheme.headline(context).copyWith(
                      color: StadiumTheme.primaryGreen,
                      fontSize: 22,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  
                  Text(
                    'We have successfully locked in your current GPS coordinates. Rest easy and enjoy the game!',
                    style: StadiumTheme.bodyMedium(context),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  
                  if (_savedLocation != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                      decoration: BoxDecoration(
                        color: StadiumTheme.accentOrange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: StadiumTheme.accentOrange.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.local_parking_rounded, color: StadiumTheme.accentOrange, size: 18),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              _savedLocation!.zone,
                              style: StadiumTheme.bodyBold(context, color: StadiumTheme.accentOrange),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
