import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/api_models.dart';

class ParkingGeometryUtils {
  // --- GENERIC HELPERS (MAP SUPPORT) ---

  static List<Polygon> generatePolygonsFromMap(
    Map<String, dynamic> data, {
    int? selectedSpotId,
    List<ParkingSpot>? realSpots,
    LatLngBounds? visibleBounds,
  }) {
    final List<Polygon> polygons = [];
    if (data['features'] == null) return polygons;

    // OPTIMIZATION: Convert List to Map for O(1) lookup
    final Map<String, ParkingSpot> spotsMap = {};
    if (realSpots != null) {
      for (final spot in realSpots) {
        spotsMap[spot.spotNumber] = spot;
      }
    }

    final features = data['features'] as List;
    int globalSpotIndex = 1;

    for (final feature in features) {
      final geometry = feature['geometry'];
      if (geometry['type'] == 'LineString') {
        final coords = geometry['coordinates'] as List;
        for (int i = 0; i < coords.length - 1; i++) {
          final p1Data = coords[i];
          final p2Data = coords[i + 1];
          final p1 = LatLng(_parseDouble(p1Data[1]), _parseDouble(p1Data[0]));
          final p2 = LatLng(_parseDouble(p2Data[1]), _parseDouble(p2Data[0]));

          // CULLING: Skip segments outside viewport
          bool shouldRender = true;
          if (visibleBounds != null) {
            const double margin = 0.0005; // ~50m buffer
            final double minLat = math.min(p1.latitude, p2.latitude);
            final double maxLat = math.max(p1.latitude, p2.latitude);
            final double minLng = math.min(p1.longitude, p2.longitude);
            final double maxLng = math.max(p1.longitude, p2.longitude);

            if (maxLat < visibleBounds.south - margin ||
                minLat > visibleBounds.north + margin ||
                maxLng < visibleBounds.west - margin ||
                minLng > visibleBounds.east + margin) {
              shouldRender = false;
            }
          }

          if (shouldRender) {
            polygons.addAll(
              _generateAngledSpotsForSegment(
                p1,
                p2,
                globalSpotIndex,
                selectedSpotId,
                realSpotsMap: spotsMap,
              ),
            );
          }

          globalSpotIndex += _calculateSpotsCount(p1, p2);
        }
      }
    }
    debugPrint('Generated ${polygons.length} polygons (visible only)');
    return polygons;
  }

  // ... (generateZonePolygonsFromMap remains mostly the same, or needs fix if I broke context earlier, but targeting generatePolygonsFromMap)

  // ...

  static List<Polygon> _generateAngledSpotsForSegment(
    LatLng p1,
    LatLng p2,
    int startIndex,
    int? selectedSpotId, {
    bool returnPointsOnly = false,
    Map<String, ParkingSpot>? realSpotsMap,
  }) {
    // Parameters for parking spots
    const double spotWidthMeters = 3.0;
    const double spotDepthMeters =
        5.0; // Length of the spot extending into street
    const double angleDegrees = 60.0; // Angle of parking

    final distanceMeters = const Distance().as(LengthUnit.Meter, p1, p2);
    final int numberOfSpots =
        (distanceMeters /
                (spotWidthMeters / math.sin(angleDegrees * math.pi / 180)))
            .floor();

    if (numberOfSpots == 0) return [];

    final List<Polygon> spots = [];
    final Distance distance = const Distance();
    final double bearing = distance.bearing(p1, p2);

    for (int i = 0; i < numberOfSpots; i++) {
      final currentSpotId = startIndex + i;
      final double offsetAlongCurb =
          i * (spotWidthMeters / math.sin(angleDegrees * math.pi / 180));

      final pStart = distance.offset(p1, offsetAlongCurb, bearing);

      final c1 = pStart;
      final c2 = distance.offset(c1, spotDepthMeters, bearing + angleDegrees);
      final widthOffset =
          spotWidthMeters / math.sin(angleDegrees * math.pi / 180);
      final c3 = distance.offset(c2, widthOffset, bearing);
      final c4 = distance.offset(c1, widthOffset, bearing);

      if (returnPointsOnly) {
        spots.add(Polygon(points: [c1, c2, c3, c4], color: Colors.transparent));
        continue;
      }

      // Determine color based on REAL status (Optimized O(1) Lookup)
      bool isOccupied = false;
      if (realSpotsMap != null) {
        final spot = realSpotsMap[currentSpotId.toString()];
        if (spot != null) {
          isOccupied = spot.status.toLowerCase() != 'available';
        }
      }

      Color color;
      double strokeWidth = 1.0;
      Color borderColor;

      if (selectedSpotId == currentSpotId) {
        color = Colors.blueAccent; // Selection Color
        borderColor = Colors.blue;
        strokeWidth = 3.0;
      } else {
        color = isOccupied ? const Color(0xFFFF1744) : const Color(0xFF00E676);
        borderColor = color;
      }

      spots.add(
        Polygon(
          points: [c1, c2, c3, c4],
          color: color.withValues(alpha: 0.5), // Slightly more opaque
          borderColor: borderColor,
          borderStrokeWidth: strokeWidth,
          isFilled: true,
        ),
      );
    }

    return spots;
  }

  /// Generates a single consolidated 'Zone' polygon for the overview map.
  /// Computes the Convex Hull of all parking segments to create one unified shape.
  static List<Polygon> generateZonePolygonsFromMap(Map<String, dynamic> data) {
    if (data['features'] == null) return [];

    final List<Polygon> zonePolygons = [];
    final features = data['features'] as List;

    for (final feature in features) {
      final geometry = feature['geometry'];

      // CASE 1: Explicit Polygon (from ZoneGeoJson)
      if (geometry['type'] == 'Polygon') {
        final rings = geometry['coordinates'] as List;
        if (rings.isNotEmpty) {
          final outerRing = rings[0] as List;
          final List<LatLng> polyPoints = [];
          for (final p in outerRing) {
            polyPoints.add(LatLng(_parseDouble(p[1]), _parseDouble(p[0])));
          }
          zonePolygons.add(
            Polygon(
              points: polyPoints,
              color: Colors.blue.withValues(alpha: 0.2),
              borderColor: Colors.blue.withValues(alpha: 0.5),
              borderStrokeWidth: 1,
              isFilled: true,
            ),
          );
        }
      }
      // CASE 2: Street Axis LineString (Auto-generated Ribbon)
      else if (geometry['type'] == 'LineString') {
        final coords = geometry['coordinates'] as List;
        final List<LatLng> pathPoints = [];

        for (final coord in coords) {
          pathPoints.add(
            LatLng(_parseDouble(coord[1]), _parseDouble(coord[0])),
          );
        }

        if (pathPoints.length < 2) continue;

        // Generate ONE continuous ribbon for this entire street
        final ribbonPoints = _generateRibbonFromPoints(pathPoints);

        zonePolygons.add(
          Polygon(
            points: ribbonPoints,
            color: Colors.blue.withValues(alpha: 0.2), // Single smooth zone
            borderColor: Colors.blue.withValues(alpha: 0.5),
            borderStrokeWidth: 1,
            isFilled: true,
          ),
        );
      }
    }
    return zonePolygons;
  }

  /// Generates a continuous Buffer/Ribbon polygon around the path.
  static List<LatLng> _generateRibbonFromPoints(List<LatLng> pathPoints) {
    const double widthMeters = 15.0; // Total width of the zone (7.5m each side)
    final double halfWidth = widthMeters / 2;
    final Distance distance = const Distance();

    final List<LatLng> leftSide = [];
    final List<LatLng> rightSide = [];

    for (int i = 0; i < pathPoints.length; i++) {
      final current = pathPoints[i];
      double bearing;

      if (i < pathPoints.length - 1) {
        bearing = distance.bearing(current, pathPoints[i + 1]);
      } else {
        bearing = distance.bearing(pathPoints[i - 1], current);
      }

      // Calculate perpendicular offsets (-90 and +90 degrees)
      // This creates a "corridor" following the street line.
      final pLeft = distance.offset(current, halfWidth, bearing - 90);
      leftSide.add(pLeft);

      final pRight = distance.offset(current, halfWidth, bearing + 90);
      rightSide.add(pRight);
    }

    // Combine to form a closed loop: Left side forward -> Right side backward
    return [...leftSide, ...rightSide.reversed];
  }

  static List<Marker> generateMarkersFromMap(
    Map<String, dynamic> data, {
    LatLngBounds? visibleBounds,
  }) {
    final List<Marker> markers = [];
    if (data['features'] == null) return markers;

    final features = data['features'] as List;
    int globalSpotIndex = 1;

    for (final feature in features) {
      final geometry = feature['geometry'];
      if (geometry['type'] == 'LineString') {
        final coords = geometry['coordinates'] as List;
        for (int i = 0; i < coords.length - 1; i++) {
          final p1Data = coords[i];
          final p2Data = coords[i + 1];
          final p1 = LatLng(_parseDouble(p1Data[1]), _parseDouble(p1Data[0]));
          final p2 = LatLng(_parseDouble(p2Data[1]), _parseDouble(p2Data[0]));

          bool shouldRender = true;
          if (visibleBounds != null) {
            const double margin = 0.0005;
            final double minLat = math.min(p1.latitude, p2.latitude);
            final double maxLat = math.max(p1.latitude, p2.latitude);
            final double minLng = math.min(p1.longitude, p2.longitude);
            final double maxLng = math.max(p1.longitude, p2.longitude);

            if (maxLat < visibleBounds.south - margin ||
                minLat > visibleBounds.north + margin ||
                maxLng < visibleBounds.west - margin ||
                minLng > visibleBounds.east + margin) {
              shouldRender = false;
            }
          }

          if (shouldRender) {
            markers.addAll(_generateMarkersForSegment(p1, p2, globalSpotIndex));
          }
          globalSpotIndex += _calculateSpotsCount(p1, p2);
        }
      }
    }
    debugPrint('Generated ${markers.length} markers (visible only)');
    return markers;
  }

  static int? getSpotNumberFromMap(Map<String, dynamic> data, LatLng point) {
    if (data['features'] == null) return null;
    final features = data['features'] as List;
    int globalSpotIndex = 1;

    for (final feature in features) {
      final geometry = feature['geometry'];
      if (geometry['type'] == 'LineString') {
        final coords = geometry['coordinates'] as List;
        for (int i = 0; i < coords.length - 1; i++) {
          final p1Data = coords[i];
          final p2Data = coords[i + 1];
          final p1 = LatLng(_parseDouble(p1Data[1]), _parseDouble(p1Data[0]));
          final p2 = LatLng(_parseDouble(p2Data[1]), _parseDouble(p2Data[0]));

          final int count = _calculateSpotsCount(p1, p2);

          // Optimization: Check bounding box of segment first if needed
          final spots = _generateAngledSpotsForSegment(
            p1,
            p2,
            globalSpotIndex,
            null,
            returnPointsOnly: true,
          );

          for (int j = 0; j < spots.length; j++) {
            if (_isPointInPolygon(point, spots[j].points)) {
              return globalSpotIndex + j;
            }
          }
          globalSpotIndex += count;
        }
      }
    }
    return null;
  }

  static LatLng? getCenterForSpotNumberFromMap(
    Map<String, dynamic> data,
    int targetNumber,
  ) {
    if (data['features'] == null) return null;
    final features = data['features'] as List;
    int globalSpotIndex = 1;

    for (final feature in features) {
      final geometry = feature['geometry'];
      if (geometry['type'] == 'LineString') {
        final coords = geometry['coordinates'] as List;
        for (int i = 0; i < coords.length - 1; i++) {
          final p1Data = coords[i];
          final p2Data = coords[i + 1];
          final p1 = LatLng(_parseDouble(p1Data[1]), _parseDouble(p1Data[0]));
          final p2 = LatLng(_parseDouble(p2Data[1]), _parseDouble(p2Data[0]));

          final count = _calculateSpotsCount(p1, p2);

          if (targetNumber >= globalSpotIndex &&
              targetNumber < globalSpotIndex + count) {
            final localIndex = targetNumber - globalSpotIndex;
            return _calculateSpotCenter(p1, p2, localIndex);
          }

          globalSpotIndex += count;
        }
      }
    }
    return null;
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  // -- Keep existing helpers --

  // Copied from ParkingMapScreen or standard lib
  static bool _isPointInPolygon(LatLng point, List<LatLng> polygon) {
    int intersectCount = 0;
    for (int i = 0; i < polygon.length; i++) {
      final p1 = polygon[i];
      final p2 = polygon[(i + 1) % polygon.length];
      if (((p1.latitude > point.latitude) != (p2.latitude > point.latitude)) &&
          (point.longitude <
              (p2.longitude - p1.longitude) *
                      (point.latitude - p1.latitude) /
                      (p2.latitude - p1.latitude) +
                  p1.longitude)) {
        intersectCount++;
      }
    }
    return (intersectCount % 2) != 0;
  }

  static int _calculateSpotsCount(LatLng p1, LatLng p2) {
    const double spotWidthMeters = 3.0;
    const double angleDegrees = 60.0;
    final distanceMeters = const Distance().as(LengthUnit.Meter, p1, p2);
    return (distanceMeters /
            (spotWidthMeters / math.sin(angleDegrees * math.pi / 180)))
        .floor();
  }

  static List<Marker> _generateMarkersForSegment(
    LatLng p1,
    LatLng p2,
    int startIndex,
  ) {
    const double spotWidthMeters = 3.0;
    const double spotDepthMeters = 5.0;
    const double angleDegrees = 60.0;

    final distance = const Distance();
    final double bearing = distance.bearing(p1, p2);
    final int numberOfSpots = _calculateSpotsCount(p1, p2);

    final List<Marker> markers = [];

    for (int i = 0; i < numberOfSpots; i++) {
      final double offsetAlongCurb =
          i * (spotWidthMeters / math.sin(angleDegrees * math.pi / 180));

      final pStart = distance.offset(p1, offsetAlongCurb, bearing);

      final double halfWidthOffset =
          (spotWidthMeters / math.sin(angleDegrees * math.pi / 180)) / 2;

      final pCenterEdge = distance.offset(pStart, halfWidthOffset, bearing);
      final pCenter = distance.offset(
        pCenterEdge,
        spotDepthMeters / 2,
        bearing + angleDegrees,
      );

      markers.add(
        Marker(
          point: pCenter,
          width: 40,
          height: 40,
          child: Center(
            child: FittedBox(
              fit: BoxFit.contain,
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Text(
                  '${startIndex + i}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    shadows: [
                      Shadow(
                        blurRadius: 4,
                        color: Colors.black,
                        offset: Offset(0, 0),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return markers;
  }

  static LatLng _calculateSpotCenter(LatLng p1, LatLng p2, int index) {
    const double spotWidthMeters = 3.0;
    const double spotDepthMeters = 5.0;
    const double angleDegrees = 60.0;

    final distance = const Distance();
    final double bearing = distance.bearing(p1, p2);

    final double offsetAlongCurb =
        index * (spotWidthMeters / math.sin(angleDegrees * math.pi / 180));

    final pStart = distance.offset(p1, offsetAlongCurb, bearing);
    final double halfWidthOffset =
        (spotWidthMeters / math.sin(angleDegrees * math.pi / 180)) / 2;
    final pCenterEdge = distance.offset(pStart, halfWidthOffset, bearing);
    final double sideAngle = bearing + angleDegrees;
    return distance.offset(pCenterEdge, spotDepthMeters / 2, sideAngle);
  }
}
