import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'stadium_theme.dart';
import 'parking_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/location_service.dart';
import 'services/map_service.dart';
import 'services/api_service.dart';
import 'widgets/stadium_button.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> with TickerProviderStateMixin {
  ParkingLocation? _savedLocation;
  Position? _currentPosition;
  bool _isLoading = true;
  bool _gpsDisabled = false;
  bool _permissionDenied = false;

  // Navigation state toggles
  bool _isNavigating = false; // Active navigation mode (turns map into close-up compass tracking HUD)
  double _distanceRemaining = 0.0;
  String _walkingTime = "";

  // Map elements
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};

  // Live stream sub
  StreamSubscription<Position>? _locationSubscription;

  // Animations
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // Pulse animation controller for the active HUD beacon
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _pulseAnimation = Tween<double>(begin: 4.0, end: 16.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Core setup delayed to avoid startup platform thread blocking
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          _initializeSystem();
        }
      });
    });
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _pulseController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  // Master check and bootstrap with Cloud Synchronization support
  Future<void> _initializeSystem() async {
    setState(() {
      _isLoading = true;
      _gpsDisabled = false;
      _permissionDenied = false;
    });

    // 1. Sync and fetch parking coordinates from cloud database if authenticated
    if (ApiService.isAuthenticated()) {
      try {
        final cloudData = await ApiService.fetchParkingLocation();
        if (cloudData != null) {
          final double lat = (cloudData['latitude'] as num).toDouble();
          final double lng = (cloudData['longitude'] as num).toDouble();
          final String note = cloudData['parking_note'] ?? 'Cloud Backup Spot';
          final String savedAtStr = cloudData['saved_at'] ?? DateTime.now().toIso8601String();

          // Write backend credentials to cache
          final prefs = await SharedPreferences.getInstance();
          await prefs.setDouble('stadium_parking_lat', lat);
          await prefs.setDouble('stadium_parking_lng', lng);
          await prefs.setString('stadium_parking_time', savedAtStr);
          await prefs.setString('stadium_parking_zone', note);
        }
      } catch (_) {
        // network failure -> fallback to local offline cache
      }
    }

    // 2. Load saved parking spot from local cache (offline cache first)
    final savedSpot = await ParkingStorage.loadParkingLocation();
    if (savedSpot == null) {
      setState(() {
        _savedLocation = null;
        _isLoading = false;
      });
      return;
    }

    _savedLocation = savedSpot;

    // 2. Verify GPS location services
    final serviceEnabled = await LocationService.isServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _gpsDisabled = true;
        _isLoading = false;
      });
      return;
    }

    // 3. Verify permissions
    final permission = await LocationService.checkAndRequestPermission();
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      setState(() {
        _permissionDenied = true;
        _isLoading = false;
      });
      return;
    }

    // 4. Start active location streams
    _startLiveTracking();
  }

  // Connects GPS listener
  void _startLiveTracking() {
    _locationSubscription?.cancel();

    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      _useMockLiveCoordinates();
      return;
    }

    // First, fetch current immediate snapshot
    Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
      timeLimit: const Duration(seconds: 3),
    ).then((pos) {
      if (mounted) {
        _updateTrackingState(pos);
      }
    }).catchError((err) {
      // Fallback mock coordinates if emulator GPS is buggy/off
      _useMockLiveCoordinates();
    });

    try {
      // Subscribe to live broadcast updates
      _locationSubscription = LocationService.getLiveLocationStream().listen(
        (pos) {
          if (mounted) {
            _updateTrackingState(pos);
          }
        },
        onError: (err) {
          _useMockLiveCoordinates();
        },
      );
    } catch (_) {
      _useMockLiveCoordinates();
    }
  }

  // Simulated live coordinate generator for immediate desktop preview
  void _useMockLiveCoordinates() {
    if (_savedLocation == null) return;
    
    // Synthesize user position 250 meters away from vehicle
    final mockPos = Position(
      latitude: _savedLocation!.latitude - 0.0018,
      longitude: _savedLocation!.longitude - 0.0012,
      timestamp: DateTime.now(),
      accuracy: 5.0,
      altitude: 10.0,
      altitudeAccuracy: 1.0,
      heading: 45.0,
      headingAccuracy: 1.0,
      speed: 1.2,
      speedAccuracy: 0.1,
    );

    _updateTrackingState(mockPos);
  }

  // Invoked reactively when live coordinate updates arrive
  void _updateTrackingState(Position position) {
    if (_savedLocation == null) return;

    final double distance = LocationService.calculateDistance(
      startLatitude: position.latitude,
      startLongitude: position.longitude,
      endLatitude: _savedLocation!.latitude,
      endLongitude: _savedLocation!.longitude,
    );

    setState(() {
      _currentPosition = position;
      _isLoading = false;
      _distanceRemaining = distance;
      _walkingTime = LocationService.estimateWalkingTime(distance);
      
      _updateMapLayers();
    });

    // Animate camera dynamically based on active state
    _animateCameraTracker();
  }

  // Refreshes polylines, user beacons, and marker layouts
  void _updateMapLayers() {
    if (_savedLocation == null || _currentPosition == null) return;

    final userLatLng = LatLng(_currentPosition!.latitude, _currentPosition!.longitude);
    final carLatLng = LatLng(_savedLocation!.latitude, _savedLocation!.longitude);

    setState(() {
      _markers.clear();
      _polylines.clear();

      // 1. User tracking marker (Electric Green beacon)
      _markers.add(
        Marker(
          markerId: const MarkerId('user_beacon'),
          position: userLatLng,
          anchor: const Offset(0.5, 0.5),
          flat: true,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: const InfoWindow(title: 'You are here'),
        ),
      );

      // 2. Car parking destination marker (Vibrant Orange stadium banner)
      _markers.add(
        Marker(
          markerId: const MarkerId('car_beacon'),
          position: carLatLng,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
          infoWindow: InfoWindow(
            title: 'My Vehicle',
            snippet: _savedLocation!.zone,
          ),
        ),
      );

      // 3. Dynamic Walking Track polyline
      final walkingPoints = MapService.generateMockWalkingRoute(userLatLng, carLatLng);
      _polylines.add(
        Polyline(
          polylineId: const PolylineId('walking_track'),
          points: walkingPoints,
          color: StadiumTheme.primaryGreen,
          width: 5,
          patterns: [PatternItem.dash(20), PatternItem.gap(10)], // sporty dashed corridor visualizer
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.squareCap,
        ),
      );
    });
  }

  // Dynamic Camera HUD controllers
  void _animateCameraTracker() {
    if (_mapController == null || _currentPosition == null || _savedLocation == null) return;

    final userLatLng = LatLng(_currentPosition!.latitude, _currentPosition!.longitude);

    if (_isNavigating) {
      // Immersive Compass HUD navigation mode: zoom close-up and align rotation with route bearing
      final bearing = LocationService.calculateBearing(
        startLatitude: _currentPosition!.latitude,
        startLongitude: _currentPosition!.longitude,
        endLatitude: _savedLocation!.latitude,
        endLongitude: _savedLocation!.longitude,
      );

      _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: userLatLng,
            zoom: 18.5,
            tilt: 45.0, // slight perspective tilt for extreme high-end cockpit view
            bearing: bearing,
          ),
        ),
      );
    } else {
      // Default: fit both markers inside host viewport bounds comfortably
      _fitMapViewport();
    }
  }

  // Adjusts camera to wrap both markers
  void _fitMapViewport() {
    if (_mapController == null || _currentPosition == null || _savedLocation == null) return;

    final userLatLng = LatLng(_currentPosition!.latitude, _currentPosition!.longitude);
    final carLatLng = LatLng(_savedLocation!.latitude, _savedLocation!.longitude);

    final bounds = MapService.getBoundsEnclosingPoints(userLatLng, carLatLng);
    _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 90.0), // 90px comfortable padding
    );
  }

  // Triggers Google map styles on completion
  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    
    // Fit viewport on load
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _fitMapViewport();
      }
    });
  }

  // Delete saved coordinates
  Future<void> _releaseParkingSpot() async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: StadiumTheme.lightCard,
          shape: RoundedRectangleBorder(borderRadius: StadiumTheme.cardRadius),
          title: Text(
            'Clear Parking Data?',
            style: StadiumTheme.headline(context).copyWith(fontSize: 20),
          ),
          content: Text(
            'This will permanently release your saved spot. Do you wish to proceed?',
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
                if (mounted) {
                  Navigator.of(context).pop(true); // Pop back to home dashboard with success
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
    // Loading State
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: StadiumTheme.lightBg,
        body: Center(
          child: CircularProgressIndicator(strokeWidth: 3, valueColor: AlwaysStoppedAnimation(StadiumTheme.primaryGreen)),
        ),
      );
    }

    // Edge Case: No Saved Parking spot
    if (_savedLocation == null) {
      return _buildEmptyState(context);
    }

    // Edge Case: GPS Services Disabled
    if (_gpsDisabled) {
      return _buildStatusFallback(
        context,
        icon: Icons.location_off_rounded,
        title: 'GPS Services Disabled',
        message: 'Please enable high-accuracy location tracking services on your device to query stadium walking routes.',
      );
    }

    // Edge Case: Permission Denied
    if (_permissionDenied) {
      return _buildStatusFallback(
        context,
        icon: Icons.lock_person_outlined,
        title: 'Location Blocked',
        message: 'Stadium routing requires location access permission. Please grant permission in your system settings.',
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // 1. Full Screen Google Map Visualizer (Light map by default)
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: LatLng(_savedLocation!.latitude, _savedLocation!.longitude),
              zoom: 16.0,
            ),
            markers: _markers,
            polylines: _polylines,
            onMapCreated: _onMapCreated,
            myLocationEnabled: false, // controlled by our custom electric dot
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: true,
            mapToolbarEnabled: false,
          ),

          // 2. Premium Translucent Custom App Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.only(top: 48, bottom: 16, left: 8, right: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0.85),
                    Colors.transparent,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.black.withOpacity(0.08),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: StadiumTheme.lightTextPrimary),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Find My Car',
                    style: StadiumTheme.headline(context).copyWith(fontSize: 20),
                  ),
                  const Spacer(),
                  // Active GPS HUD compass mode alert
                  if (_isNavigating)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: StadiumTheme.primaryGreen.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: StadiumTheme.primaryGreen.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedBuilder(
                            animation: _pulseAnimation,
                            builder: (context, child) {
                              return Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: StadiumTheme.primaryGreen,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: StadiumTheme.primaryGreen.withOpacity(0.5),
                                      blurRadius: _pulseAnimation.value,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            'LIVE NAVIGATION ON',
                            style: TextStyle(
                              color: StadiumTheme.primaryGreen,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (ApiService.isAuthenticated())
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: StadiumTheme.primaryGreen.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: StadiumTheme.primaryGreen.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_done_rounded, color: StadiumTheme.primaryGreen, size: 12),
                          const SizedBox(width: 6),
                          const Text(
                            'CLOUD BACKED',
                            style: TextStyle(
                              color: StadiumTheme.primaryGreenDark,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          // 3. Float Recenter Map HUD button
          Positioned(
            right: 16,
            bottom: 240, // sits comfortably above Info Bottom Sheet
            child: FloatingActionButton(
              heroTag: 'recenter_btn',
              onPressed: () {
                setState(() {
                  _isNavigating = false; // exits tight camera tracking
                });
                _fitMapViewport();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Map recentered to show overall path'),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 1),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
              },
              backgroundColor: StadiumTheme.lightCard,
              foregroundColor: Colors.black87,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: StadiumTheme.lightBorder, width: 1),
              ),
              elevation: 4,
              child: const Icon(Icons.my_location_rounded),
            ),
          ),

          // 4. Immersive Dynamic Bottom HUD Panel
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: _buildHUDPanel(context),
          ),
        ],
      ),
    );
  }

  // --- Dynamic Bottom HUD Info Card ---
  Widget _buildHUDPanel(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: StadiumTheme.lightCard,
        borderRadius: StadiumTheme.cardRadius,
        border: Border.all(
          color: StadiumTheme.lightBorder,
          width: 1,
        ),
        boxShadow: StadiumTheme.softShadow(context),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Saved Zone Header Details
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.local_parking_rounded, color: StadiumTheme.accentOrange, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    _savedLocation!.zone,
                    style: StadiumTheme.subheadline(context).copyWith(
                      color: Colors.black87,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent, size: 20),
                tooltip: 'Clear Spot data',
                onPressed: _releaseParkingSpot,
              ),
            ],
          ),
          const Divider(height: 16, thickness: 1),

          // Live Walk Stats Grid
          Row(
            children: [
              // Distance column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DISTANCE LEFT',
                      style: StadiumTheme.caption(context),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      LocationService.formatDistance(_distanceRemaining),
                      style: StadiumTheme.headline(context).copyWith(
                        color: StadiumTheme.primaryGreen,
                        fontSize: 22,
                      ),
                    ),
                  ],
                ),
              ),

              // Divider
              Container(
                height: 32,
                width: 1,
                color: StadiumTheme.lightBorder,
                margin: const EdgeInsets.symmetric(horizontal: 16),
              ),

              // Walking time column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WALK DURATION',
                      style: StadiumTheme.caption(context),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.directions_walk_rounded,
                          size: 20,
                          color: StadiumTheme.lightTextPrimary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _walkingTime,
                          style: StadiumTheme.headline(context).copyWith(fontSize: 22),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Control Button
          StadiumButton(
            label: _isNavigating ? 'Stop Live Navigation' : 'Start Walk Guide',
            icon: _isNavigating ? Icons.navigation_rounded : Icons.explore_rounded,
            customGradient: _isNavigating ? StadiumTheme.orangeGradient : StadiumTheme.sportGradient,
            onPressed: () {
              setState(() {
                _isNavigating = !_isNavigating;
              });
              if (_isNavigating) {
                // Auto-trigger navigation camera tracking snap
                _animateCameraTracker();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Compass Walk navigation HUD mode is active! Map auto-aligns to your direction.'),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
              } else {
                _fitMapViewport();
              }
            },
          ),
        ],
      ),
    );
  }

  // --- Stadium Status Fallback Screen (for Permission/GPS issues) ---
  Widget _buildStatusFallback(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Scaffold(
      backgroundColor: StadiumTheme.lightBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Find My Car'),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: StadiumTheme.accentOrange.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: StadiumTheme.accentOrange, size: 36),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                style: StadiumTheme.headline(context).copyWith(fontSize: 22),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: StadiumTheme.bodyMedium(context).copyWith(height: 1.4),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              StadiumButton(
                label: 'Retry Connection',
                icon: Icons.refresh_rounded,
                onPressed: _initializeSystem,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Empty State Screen (if opened directly without a saved location) ---
  Widget _buildEmptyState(BuildContext context) {
    return Scaffold(
      backgroundColor: StadiumTheme.lightBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Find My Car'),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: StadiumTheme.primaryGreen.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.directions_car_filled_outlined, color: StadiumTheme.primaryGreen, size: 36),
              ),
              const SizedBox(height: 24),
              Text(
                'No Active Parking Saved',
                style: StadiumTheme.headline(context).copyWith(fontSize: 22),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'You haven\'t saved a stadium parking spot yet. Please save your spot on the dashboard before attempting navigation.',
                style: StadiumTheme.bodyMedium(context).copyWith(height: 1.4),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              StadiumButton(
                label: 'Return to Dashboard',
                icon: Icons.dashboard_rounded,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
