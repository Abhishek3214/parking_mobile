import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapService {
  // Generates a beautiful curved walking track surrounding the stadium structure
  // instead of a raw straight line, making mock routing look incredibly premium.
  static List<LatLng> generateMockWalkingRoute(LatLng start, LatLng end) {
    final List<LatLng> route = [];
    
    // Add starting point
    route.add(start);

    // Calculate delta differences
    final double latDiff = end.latitude - start.latitude;
    final double lngDiff = end.longitude - start.longitude;

    // We synthesize a realistic stadium corridor walk path:
    // Segment 1: Exit parking zone (walk straight north or south first)
    final double step1Lat = start.latitude + (latDiff * 0.15);
    final double step1Lng = start.longitude + (lngDiff * 0.05);
    route.add(LatLng(step1Lat, step1Lng));

    // Segment 2: Turn towards stadium inner gate loop (arc layout)
    final double step2Lat = start.latitude + (latDiff * 0.45);
    final double step2Lng = start.longitude + (lngDiff * 0.25);
    route.add(LatLng(step2Lat, step2Lng));

    // Segment 3: Stadium outer walkway curvature (beautiful Bezier-like sweep)
    final double step3Lat = start.latitude + (latDiff * 0.70);
    final double step3Lng = start.longitude + (lngDiff * 0.50);
    route.add(LatLng(step3Lat, step3Lng));

    // Segment 4: Ring road lane switch approach
    final double step4Lat = start.latitude + (latDiff * 0.85);
    final double step4Lng = start.longitude + (lngDiff * 0.80);
    route.add(LatLng(step4Lat, step4Lng));

    // Add final end point
    route.add(end);

    return route;
  }

  // Auto-fits camera boundary enclosing both user current location and car parking pin
  static LatLngBounds getBoundsEnclosingPoints(LatLng point1, LatLng point2) {
    double southWestLat = point1.latitude < point2.latitude ? point1.latitude : point2.latitude;
    double southWestLng = point1.longitude < point2.longitude ? point1.longitude : point2.longitude;
    double northEastLat = point1.latitude > point2.latitude ? point1.latitude : point2.latitude;
    double northEastLng = point1.longitude > point2.longitude ? point1.longitude : point2.longitude;

    return LatLngBounds(
      southwest: LatLng(southWestLat, southWestLng),
      northeast: LatLng(northEastLat, northEastLng),
    );
  }
}
