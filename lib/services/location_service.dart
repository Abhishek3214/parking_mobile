import 'dart:async';
import 'dart:io';
import 'package:geolocator/geolocator.dart';

class LocationService {
  // Check if location service is enabled with a 2-second timeout to avoid platform hangs
  static Future<bool> isServiceEnabled() async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return true; // Return mock value immediately for widget tests
    }
    try {
      return await Geolocator.isLocationServiceEnabled()
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      return false; // Treat as disabled/unavailable if it hangs or throws
    }
  }

  // Check and request location permission with a 2-second timeout
  static Future<LocationPermission> checkAndRequestPermission() async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return LocationPermission.always; // Return mock value immediately for widget tests
    }
    try {
      LocationPermission permission = await Geolocator.checkPermission()
          .timeout(const Duration(seconds: 2));
      
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission()
            .timeout(const Duration(seconds: 2));
      }
      
      return permission;
    } catch (_) {
      return LocationPermission.denied; // Treat as denied if it hangs or throws
    }
  }

  // Expose a live location stream
  static Stream<Position> getLiveLocationStream() {
    // Configure location update triggers (high accuracy, update every 2 meters)
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 2, // triggers update only when moving more than 2 meters
    );
    
    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }

  // Calculate distance in meters between two coordinates
  static double calculateDistance({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  // Calculate bearing (angle) in degrees between two coordinates
  static double calculateBearing({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    return Geolocator.bearingBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  // Formats walking time and distance elegantly
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return "${meters.toStringAsFixed(0)} m";
    } else {
      final km = meters / 1000.0;
      return "${km.toStringAsFixed(1)} km";
    }
  }

  // Estimates walking time based on standard human walking pace (~1.3 m/s or 4.7 km/h)
  static String estimateWalkingTime(double meters) {
    const double walkingSpeedMeterPerSecond = 1.3;
    final double seconds = meters / walkingSpeedMeterPerSecond;
    final int minutes = (seconds / 60.0).round();

    if (minutes <= 0) {
      return "< 1 min";
    } else if (minutes == 1) {
      return "1 min";
    } else {
      return "$minutes mins";
    }
  }
}
