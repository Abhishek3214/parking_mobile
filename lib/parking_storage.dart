import 'package:shared_preferences/shared_preferences.dart';

class ParkingLocation {
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final String zone;

  ParkingLocation({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    required this.zone,
  });

  // String formatting helper for timestamp
  String get formattedTime {
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    final day = timestamp.day.toString().padLeft(2, '0');
    final month = _getMonthName(timestamp.month);
    return "$day $month, $hour:$minute";
  }

  static String _getMonthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    if (month >= 1 && month <= 12) {
      return months[month - 1];
    }
    return '';
  }
}

class ParkingStorage {
  static const String _keyLat = 'stadium_parking_lat';
  static const String _keyLng = 'stadium_parking_lng';
  static const String _keyTime = 'stadium_parking_time';
  static const String _keyZone = 'stadium_parking_zone';

  // Save the parking details
  static Future<void> saveParkingLocation({
    required double latitude,
    required double longitude,
    required String zone,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyLat, latitude);
    await prefs.setDouble(_keyLng, longitude);
    await prefs.setString(_keyTime, DateTime.now().toIso8601String());
    await prefs.setString(_keyZone, zone);
  }

  // Load the saved parking details, returns null if no spot is saved
  static Future<ParkingLocation?> loadParkingLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble(_keyLat);
    final lng = prefs.getDouble(_keyLng);
    final timeStr = prefs.getString(_keyTime);
    final zone = prefs.getString(_keyZone);

    if (lat == null || lng == null || timeStr == null || zone == null) {
      return null;
    }

    try {
      final timestamp = DateTime.parse(timeStr);
      return ParkingLocation(
        latitude: lat,
        longitude: lng,
        timestamp: timestamp,
        zone: zone,
      );
    } catch (_) {
      return null;
    }
  }

  // Clear saved parking details
  static Future<void> clearParkingLocation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyLat);
    await prefs.remove(_keyLng);
    await prefs.remove(_keyTime);
    await prefs.remove(_keyZone);
  }

  // Generate a random stadium zone for a fun and immersive feel
  static String generateSmartZone() {
    final List<String> sections = ['North Gate', 'South Gate', 'West Gate', 'East Gate', 'Executive Lounge'];
    final List<String> tiers = ['Tier 1 (VIP)', 'Tier 2 (Premium)', 'Tier 3 (General)'];
    final List<String> blocks = ['Block A', 'Block B', 'Block C', 'Block D', 'Block E'];
    
    sections.shuffle();
    tiers.shuffle();
    blocks.shuffle();

    return "${sections.first} - ${blocks.first} (${tiers.first})";
  }
}
