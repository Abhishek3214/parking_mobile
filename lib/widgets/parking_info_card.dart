import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../stadium_theme.dart';
import '../parking_storage.dart';

class ParkingInfoCard extends StatelessWidget {
  final ParkingLocation? location;
  final VoidCallback? onClear;

  const ParkingInfoCard({
    super.key,
    required this.location,
    this.onClear,
  });

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: StadiumTheme.primaryGreen, size: 20),
            const SizedBox(width: 10),
            Text(
              'Copied $label to clipboard',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        backgroundColor: StadiumTheme.lightCard,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (location == null) {
      return _buildEmptyState(context);
    }

    return _buildSavedState(context, location!);
  }

  // --- Saved State Layout ---
  Widget _buildSavedState(BuildContext context, ParkingLocation loc) {
    return Container(
      decoration: BoxDecoration(
        color: StadiumTheme.lightCard,
        borderRadius: StadiumTheme.cardRadius,
        border: Border.all(
          color: StadiumTheme.lightBorder,
          width: 1,
        ),
        boxShadow: StadiumTheme.softShadow(context),
      ),
      child: ClipRRect(
        borderRadius: StadiumTheme.cardRadius,
        child: Stack(
          children: [
            // Emerald green highlight sidebar representing turf
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 6,
                color: StadiumTheme.primaryGreen,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top badge row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Status Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: StadiumTheme.primaryGreen.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: StadiumTheme.primaryGreen.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: StadiumTheme.primaryGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Location Saved',
                              style: TextStyle(
                                color: StadiumTheme.primaryGreenDark,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      // Clear button
                      if (onClear != null)
                        IconButton(
                          onPressed: onClear,
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                            size: 20,
                          ),
                          tooltip: 'Clear saved parking',
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Zone Info
                  Text(
                    'PARKING ZONE',
                    style: StadiumTheme.caption(context, color: StadiumTheme.lightTextSecondary),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.local_parking_rounded,
                        color: StadiumTheme.accentOrange,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          loc.zone,
                          style: StadiumTheme.headline(context).copyWith(
                            fontSize: 18,
                            color: StadiumTheme.lightTextPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24, thickness: 1),

                  // Coordinates & Timestamp Grid
                  Row(
                    children: [
                      // Coordinates column
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'COORDINATES',
                              style: StadiumTheme.caption(context),
                            ),
                            const SizedBox(height: 6),
                            GestureDetector(
                              onTap: () => _copyToClipboard(
                                context, 
                                "${loc.latitude}, ${loc.longitude}", 
                                "Coordinates"
                              ),
                              child: MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        "${loc.latitude.toStringAsFixed(5)}, ${loc.longitude.toStringAsFixed(5)}",
                                        style: StadiumTheme.bodyBold(context),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.copy,
                                      size: 14,
                                      color: Colors.black45,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      // Splitter
                      Container(
                        height: 36,
                        width: 1,
                        color: StadiumTheme.lightBorder,
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                      ),

                      // Time column
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SAVED TIME',
                              style: StadiumTheme.caption(context),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                  color: StadiumTheme.lightTextSecondary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    loc.formattedTime,
                                    style: StadiumTheme.bodyBold(context),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Empty State Layout ---
  Widget _buildEmptyState(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      decoration: BoxDecoration(
        color: StadiumTheme.lightCard,
        borderRadius: StadiumTheme.cardRadius,
        border: Border.all(
          color: StadiumTheme.lightBorder,
          width: 1.5,
          style: BorderStyle.solid,
        ),
        boxShadow: StadiumTheme.softShadow(context),
      ),
      child: Column(
        children: [
          // Graphic container for locker / stadium token
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: StadiumTheme.accentOrange.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.no_meeting_room_outlined, // elegant locker/gate look
              color: StadiumTheme.accentOrange,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          
          Text(
            'No Parking Location Saved',
            style: StadiumTheme.headline(context).copyWith(
              fontSize: 18,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          
          Text(
            'Once you arrive at the stadium parking lot, tap "Save Current Parking" to register your spot. We will lock in your exact coordinates so you can find it later.',
            style: StadiumTheme.bodyMedium(context).copyWith(
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
