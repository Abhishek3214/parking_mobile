import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../stadium_theme.dart';
import '../parking_storage.dart';

class MapPreview extends StatefulWidget {
  final ParkingLocation? savedLocation;
  final LatLng? liveLocation;
  final bool isLoadingLiveLocation;

  const MapPreview({
    super.key,
    required this.savedLocation,
    required this.liveLocation,
    this.isLoadingLiveLocation = false,
  });

  @override
  State<MapPreview> createState() => _MapPreviewState();
}

class _MapPreviewState extends State<MapPreview> with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  late AnimationController _radarController;
  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _updateMarkers();
  }

  @override
  void didUpdateWidget(MapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateMarkers();
    _animateToLocation();
  }

  @override
  void dispose() {
    _radarController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  void _updateMarkers() {
    setState(() {
      _markers.clear();
      
      // Saved location marker (Orange accent indicator)
      if (widget.savedLocation != null) {
        _markers.add(
          Marker(
            markerId: const MarkerId('saved_parking'),
            position: LatLng(widget.savedLocation!.latitude, widget.savedLocation!.longitude),
            infoWindow: InfoWindow(
              title: 'Your Vehicle',
              snippet: widget.savedLocation!.zone,
            ),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
          ),
        );
      }

      // Live location marker (Turf Green indicator)
      if (widget.liveLocation != null) {
        _markers.add(
          Marker(
            markerId: const MarkerId('live_location'),
            position: widget.liveLocation!,
            infoWindow: const InfoWindow(title: 'You are here'),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          ),
        );
      }
    });
  }

  void _animateToLocation() {
    if (_mapController == null) return;
    
    LatLng? target;
    if (widget.savedLocation != null) {
      target = LatLng(widget.savedLocation!.latitude, widget.savedLocation!.longitude);
    } else if (widget.liveLocation != null) {
      target = widget.liveLocation;
    }

    if (target != null) {
      _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: target, zoom: 16.5),
        ),
      );
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _animateToLocation();
  }

  @override
  Widget build(BuildContext context) {
    final boxDecoration = BoxDecoration(
      color: StadiumTheme.lightCard,
      borderRadius: StadiumTheme.cardRadius,
      border: Border.all(
        color: StadiumTheme.lightBorder,
        width: 1,
      ),
      boxShadow: StadiumTheme.softShadow(context),
    );

    return Container(
      height: 260,
      decoration: boxDecoration,
      child: ClipRRect(
        borderRadius: StadiumTheme.cardRadius,
        child: Stack(
          children: [
            // Master Map Widget / Scanner Fallback
            _buildMapOrFallback(context),

            // Top overlay showing current tracking status
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      widget.savedLocation != null ? Icons.gps_fixed : Icons.gps_off_rounded,
                      size: 14,
                      color: widget.savedLocation != null ? StadiumTheme.primaryGreen : Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.savedLocation != null 
                          ? 'Vehicle Saved Marker Active'
                          : widget.isLoadingLiveLocation 
                              ? 'Locating Vehicle...' 
                              : 'Waiting for coordinates',
                      style: StadiumTheme.caption(context).copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapOrFallback(BuildContext context) {
    // If we have saved location or live location, render Google Maps
    final targetLatLng = widget.savedLocation != null
        ? LatLng(widget.savedLocation!.latitude, widget.savedLocation!.longitude)
        : widget.liveLocation;

    if (targetLatLng != null) {
      return GoogleMap(
        initialCameraPosition: CameraPosition(
          target: targetLatLng,
          zoom: 16.5,
        ),
        markers: _markers,
        onMapCreated: _onMapCreated,
        myLocationEnabled: false,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        compassEnabled: false,
        mapToolbarEnabled: false,
      );
    }

    // Interactive radar scanning fallback in Court Light theme
    return Container(
      color: const Color(0xFFF1F5F9),
      child: Center(
        child: AnimatedBuilder(
          animation: _radarController,
          builder: (context, child) {
            return CustomPaint(
              painter: RadarPainter(
                animationValue: _radarController.value,
              ),
              child: const SizedBox(
                width: 200,
                height: 200,
              ),
            );
          },
        ),
      ),
    );
  }
}

// Custom Painter to build a premium futuristic radar scanner (Light Theme)
class RadarPainter extends CustomPainter {
  final double animationValue;

  RadarPainter({required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    final gridPaint = Paint()
      ..color = StadiumTheme.primaryGreenDark.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Draw grid rings
    canvas.drawCircle(center, maxRadius * 0.3, gridPaint);
    canvas.drawCircle(center, maxRadius * 0.6, gridPaint);
    canvas.drawCircle(center, maxRadius * 0.9, gridPaint);

    // Draw crosshair axes
    canvas.drawLine(Offset(center.dx - maxRadius, center.dy), Offset(center.dx + maxRadius, center.dy), gridPaint);
    canvas.drawLine(Offset(center.dx, center.dy - maxRadius), Offset(center.dx, center.dy + maxRadius), gridPaint);

    // Draw expanding radar wave
    final wavePaint = Paint()
      ..color = StadiumTheme.primaryGreenDark.withOpacity(1.0 - animationValue)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    
    canvas.drawCircle(center, maxRadius * animationValue, wavePaint);

    // Draw blinking radar stadium beacon in the center
    final corePaint = Paint()
      ..color = StadiumTheme.accentOrangeDark
      ..style = PaintingStyle.fill;
    
    canvas.drawCircle(center, 6, corePaint);

    // Pulsing outer aura of core beacon
    final auraPaint = Paint()
      ..color = StadiumTheme.accentOrangeDark.withOpacity(0.4 * (1.0 - (animationValue * 2 % 1.0)))
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, 6 + 12 * (animationValue * 2 % 1.0), auraPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
