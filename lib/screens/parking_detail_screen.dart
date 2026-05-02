import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data/models/api_models.dart';
import '../data/static/parking_shapes.dart';
import '../data/utils/parking_geometry_utils.dart';
import 'booking_screen.dart';

class ParkingDetailScreen extends StatefulWidget {
  final ParkingLocation location;

  const ParkingDetailScreen({super.key, required this.location});

  @override
  State<ParkingDetailScreen> createState() => _ParkingDetailScreenState();
}

class _ParkingDetailScreenState extends State<ParkingDetailScreen>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  double _currentZoom = 18.0;
  int? _selectedSpotId;
  LatLngBounds? _visibleBounds; // CULLING STATE

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _searchSpot() {
    final query = _searchController.text;
    if (query.isEmpty) return;

    final spotNumber = int.tryParse(query);
    if (spotNumber != null) {
      LatLng? center;
      if (widget.location.geoJson != null) {
        center = ParkingGeometryUtils.getCenterForSpotNumberFromMap(
          widget.location.geoJson!,
          spotNumber,
        );
      }

      if (center != null) {
        // Close keyboard
        FocusScope.of(context).unfocus();

        // Animate to spot
        _animatedMapMove(center, 21.0); // High zoom to see number

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Navigating to spot #$spotNumber'),
            backgroundColor: const Color(0xFF304FFE),
            duration: const Duration(seconds: 1),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Spot not found'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = widget.location;
    final center = LatLng(
      location.latitude ?? 33.3152,
      location.longitude ?? 44.3661,
    );

    // Determine points for bounds
    List<LatLng> points;
    if (location.geoJson != null) {
      // Estimate bounds from the polygons generated from GeoJSON
      final polygons = ParkingGeometryUtils.generatePolygonsFromMap(
        location.geoJson!,
      );
      if (polygons.isNotEmpty) {
        points = polygons.expand((p) => p.points).toList();
      } else {
        points = [center]; // Fallback
      }
    } else {
      points = ParkingShapes.getShapeForLocation(location.id, center);
    }

    final isVisualized = location.geoJson != null;

    return Scaffold(
      body: Stack(
        children: [
          // 1. BASE LAYER: Full Screen Map
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Calculate limits based on polygon bounds + flexible buffer
                // Buffer of 0.03 allows moving the edge of the polygon to the center of screen easily.
                LatLngBounds bounds;
                if (points.isNotEmpty && points.length > 2) {
                  final tightBounds = LatLngBounds.fromPoints(points);
                  const double flexibilityBuffer = 0.03;
                  bounds = LatLngBounds(
                    LatLng(
                      tightBounds.south - flexibilityBuffer,
                      tightBounds.west - flexibilityBuffer,
                    ),
                    LatLng(
                      tightBounds.north + flexibilityBuffer,
                      tightBounds.east + flexibilityBuffer,
                    ),
                  );
                } else {
                  // Default bounds if no shape
                  bounds = LatLngBounds(
                    LatLng(center.latitude - 0.01, center.longitude - 0.01),
                    LatLng(center.latitude + 0.01, center.longitude + 0.01),
                  );
                }

                return FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 18.0, // Start closer for detail
                    minZoom: 15.0, // Allow zooming out
                    maxZoom: 22.0, // Allow very close zoom for individual spots
                    // Key Feature: Constrain camera so user can't lose the spot
                    cameraConstraint: CameraConstraint.contain(bounds: bounds),
                    onTap: (tapPosition, point) {
                      if (isVisualized) {
                        int? spotId;
                        if (location.geoJson != null) {
                          spotId = ParkingGeometryUtils.getSpotNumberFromMap(
                            location.geoJson!,
                            point,
                          );
                        }

                        setState(() {
                          _selectedSpotId = spotId;
                        });

                        // Close keyboard if open
                        FocusScope.of(context).unfocus();
                      }
                    },
                    onPositionChanged: (position, hasGesture) {
                      bool shouldSetState = false;
                      if (position.zoom != null &&
                          (position.zoom! >= 19.0) != (_currentZoom >= 19.0)) {
                        _currentZoom = position.zoom!;
                        shouldSetState = true;
                      }

                      // Update bounds
                      if (_mapController.camera.visibleBounds !=
                          _visibleBounds) {
                        _visibleBounds = _mapController.camera.visibleBounds;
                        shouldSetState = true;
                      }

                      if (shouldSetState) {
                        setState(() {});
                      }
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}@2x.png',
                    ),
                    PolygonLayer(
                      polygons: _buildPolygons(
                        location,
                        points,
                        _visibleBounds ??
                            LatLngBounds(
                              LatLng(
                                center.latitude - 0.002,
                                center.longitude - 0.002,
                              ),
                              LatLng(
                                center.latitude + 0.002,
                                center.longitude + 0.002,
                              ),
                            ),
                      ),
                    ),
                    if (isVisualized && _currentZoom >= 19.0)
                      MarkerLayer(
                        markers: _buildMarkers(location, _visibleBounds),
                      ),
                  ],
                );
              },
            ),
          ),

          // 3. Search Bar
          if (isVisualized)
            Positioned(
              top: 50,
              left: 80, // Leave space for back button
              right: 20,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'ادخل رقم الموقف',
                    hintStyle: GoogleFonts.cairo(color: Colors.grey),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Color(0xFF304FFE),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    suffixIcon: IconButton(
                      icon: const Icon(
                        Icons.arrow_forward_rounded,
                        color: Color(0xFF304FFE),
                      ),
                      onPressed: _searchSpot,
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _searchSpot(),
                ),
              ),
            ),

          // 2. Map Actions (Back Button)
          Positioned(
            top: 50,
            left: 20,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: Colors.black87,
                  size: 24,
                ),
              ),
            ),
          ),

          // 3. Zoom Controls
          AnimatedPositioned(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOutCubic,
            right: 16,
            // Move zoom controls up when panel is visible
            bottom: _selectedSpotId != null ? 360 : 40,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildZoomButton(Icons.add_rounded, () {
                    _animatedMapMove(
                      _mapController.camera.center,
                      _mapController.camera.zoom + 1,
                    );
                  }),
                  Container(height: 1, width: 32, color: Colors.grey[200]),
                  _buildZoomButton(Icons.remove_rounded, () {
                    _animatedMapMove(
                      _mapController.camera.center,
                      _mapController.camera.zoom - 1,
                    );
                  }),
                ],
              ),
            ),
          ),

          // 4. Bottom Panel (Details + Booking)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOutCubic,
            bottom: _selectedSpotId != null ? 0 : -400, // Hide off-screen
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 30,
                    offset: const Offset(0, -10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Add Close Button (Optional but good UX? User didn't ask, but tapping outside to close might be needed).
                  // For now just stick to requirements.

                  // Title Area
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Rating Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8E1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: Color(0xFFFFB300),
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${location.rating ?? 4.8}',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: const Color(0xFFFFB300),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Title
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              location.name,
                              style: GoogleFonts.cairo(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                              textAlign: TextAlign.right,
                            ),
                            Text(
                              location.address,
                              style: GoogleFonts.cairo(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                              textAlign: TextAlign.right,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Stats Grid
                  Row(
                    children: [
                      _buildStatItem(
                        Icons.attach_money,
                        '${location.hourlyRate ?? 1000}',
                        'د.ع/س',
                      ),
                      const SizedBox(width: 16),
                      // Update Available Spots to show Selected Spot Number if applicable or just generic
                      _buildStatItem(
                        Icons.local_parking_rounded,
                        _selectedSpotId != null
                            ? '$_selectedSpotId'
                            : '${location.availableSpots}',
                        _selectedSpotId != null ? 'رقم الموقف' : 'متاح',
                      ),
                      const SizedBox(width: 16),
                      _buildStatItem(Icons.timer_outlined, '24/7', 'العمل'),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // Booking Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_selectedSpotId == null) return;

                        // Force rate to 1000
                        int price = 1000;

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => BookingScreen(
                              spotNumber: _selectedSpotId.toString(),
                              locationId: location.id,
                              pricePerHour: price,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 10,
                        shadowColor: const Color(
                          0xFF304FFE,
                        ).withValues(alpha: 0.3),
                      ),
                      child: Ink(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF304FFE), Color(0xFF5B4DFF)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Container(
                          alignment: Alignment.center,
                          child: Text(
                            'حجز موقف',
                            style: GoogleFonts.cairo(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _animatedMapMove(LatLng destLocation, double destZoom) {
    final camera = _mapController.camera;
    final latTween = Tween<double>(
      begin: camera.center.latitude,
      end: destLocation.latitude,
    );
    final lngTween = Tween<double>(
      begin: camera.center.longitude,
      end: destLocation.longitude,
    );
    final zoomTween = Tween<double>(begin: camera.zoom, end: destZoom);

    final controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    final animation = CurvedAnimation(
      parent: controller,
      curve: Curves.easeOutCubic,
    );

    controller.addListener(() {
      _mapController.move(
        LatLng(latTween.evaluate(animation), lngTween.evaluate(animation)),
        zoomTween.evaluate(animation),
      );
    });

    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        controller.dispose();
      }
    });

    controller.forward();
  }

  Widget _buildZoomButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Icon(icon, color: const Color(0xFF1A1A2E), size: 22),
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FB),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFF304FFE), size: 22),
            const SizedBox(height: 8),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  List<Polygon> _buildPolygons(
    ParkingLocation location,
    List<LatLng> points,
    LatLngBounds? bounds,
  ) {
    if (location.geoJson != null) {
      return ParkingGeometryUtils.generatePolygonsFromMap(
        location.geoJson!,
        selectedSpotId: _selectedSpotId,
        realSpots: location.spots,
        visibleBounds: bounds,
      );
    } else {
      return [
        Polygon(
          points: points,
          color: const Color(0xFF304FFE).withValues(alpha: 0.3),
          borderColor: const Color(0xFF304FFE),
          borderStrokeWidth: 3,
          isFilled: true,
        ),
      ];
    }
  }

  List<Marker> _buildMarkers(ParkingLocation location, LatLngBounds? bounds) {
    if (location.geoJson != null) {
      return ParkingGeometryUtils.generateMarkersFromMap(
        location.geoJson!,
        visibleBounds: bounds,
      );
    }
    return [];
  }
}
