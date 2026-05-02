import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:nahdat_aliraq/data/providers/locations_provider.dart';
import '../data/models/api_models.dart';
import '../data/services/api_service.dart';
import '../data/static/parking_shapes.dart';
import '../data/utils/parking_geometry_utils.dart';
import '../data/services/cached_tile_provider.dart';

import 'parking_detail_screen.dart';
import '../utils/location_service.dart';

class ParkingMapScreen extends ConsumerStatefulWidget {
  const ParkingMapScreen({super.key});

  @override
  ConsumerState<ParkingMapScreen> createState() => _ParkingMapScreenState();
}

class _ParkingMapScreenState extends ConsumerState<ParkingMapScreen>
    with TickerProviderStateMixin {
      
  final MapController _mapController = MapController();
  int _currentStyleIndex = 0;

  // API Service

  // State variables
  ParkingLocation? _selectedLocation; // Currently selected parking location

  // Baghdad Coordinates (Updated to Al Rubei Street Real Location)
  final LatLng _centerBaghdad = const LatLng(33.3240, 44.4505);

  // Free & Beautiful Map Styles - 100% FREE!
  final List<Map<String, String>> _mapStyles = [
    {
      'name': 'داكن',
      'nameEn': 'Dark Matter',
      'url': 'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png',
    },
    {
      'name': 'فاتح',
      'nameEn': 'Positron',
      'url': 'https://basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
    },
    {
      'name': 'ملون',
      'nameEn': 'Voyager',
      'url':
          'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
    },
  ];

  @override
  void initState() {
    super.initState();
    // Fetch parking locations from API
    // _fetchParkingLocations();

    // Check GPS
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        LocationService.checkAndRequestLocationService(context);
      }
    });
  }

  // Cache for calculated polygon geometries to avoid re-parsing on every frame
  final Map<String, List<List<LatLng>>> _cachedPolygonPoints = {};

  // Future<void> _fetchParkingLocations() async {
  //   setState(() {
  //     _isLoading = true;
  //     _errorMessage = null;
  //   });

  //   try {
  //     // Try to fetch from API
  //     final locations = await _apiService.getLocations();
  //     _parkingLocations = locations;

  //     // ***********************************************
  //     // REMOVED HARDCODED TEST DATA
  //     // ***********************************************

  //     // Pre-calculate polygon points
  //     _cachedPolygonPoints.clear();
  //     for (final location in _parkingLocations) {
  //       if (location.zoneGeoJson != null) {
  //         // 1. Prefer Explicit Zone Polygon (User Provided)
  //         final polys = ParkingGeometryUtils.generateZonePolygonsFromMap(
  //           location.zoneGeoJson!,
  //         );
  //         _cachedPolygonPoints[location.id] = polys
  //             .map((p) => p.points)
  //             .toList();
  //       } else if (location.geoJson != null) {
  //         // 2. Fallback to calculating Ribbons from Street Axis lines
  //         final polys = ParkingGeometryUtils.generateZonePolygonsFromMap(
  //           location.geoJson!,
  //         );
  //         _cachedPolygonPoints[location.id] = polys
  //             .map((p) => p.points)
  //             .toList();
  //       } else if (location.latitude != null && location.longitude != null) {
  //         final center = LatLng(location.latitude!, location.longitude!);
  //         _cachedPolygonPoints[location.id] = [
  //           ParkingShapes.getShapeForLocation(location.id, center),
  //         ];
  //       }
  //     }

  //     setState(() {
  //       _isLoading = false;
  //     });
  //   } catch (e) {
  //     if (!mounted) return;
  //     setState(() {
  //       _errorMessage = e.toString();
  //       _isLoading = false;
  //     });
  //   }
  // }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'available':
        return const Color(0xFF00D68F);
      case 'moderate':
        return const Color(0xFFFFAA00);
      case 'limited':
        return const Color(0xFFFF3D71);
      case 'full':
        return const Color(0xFF8B0000);
      default:
        return const Color(0xFF00D68F);
    }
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

  void _onMarkerTap(ParkingLocation location) {
    setState(() {
      _selectedLocation = location;
    });

    if (location.latitude != null && location.longitude != null) {
      // Zoom in slightly less to keep context if it's a zone
      _animatedMapMove(LatLng(location.latitude!, location.longitude!), 16);
    }
  }

  void _closeDetailsCard() {
    setState(() {
      _selectedLocation = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final locationsState = ref.watch(locationsProvider);
    final locations = locationsState.asData?.value ?? [];
    
    final isDarkMode = _currentStyleIndex == 0;


    return Scaffold(
      backgroundColor: isDarkMode
          ? const Color(0xFF0D1B2A)
          : const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          // 1. Beautiful Carto Map Layer (100% FREE!)
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _centerBaghdad,
                initialZoom: 13.0, // Zoomed out for city view (Baghdad)
                minZoom: 3,
                maxZoom: 18,
                onTap: _handleMapTap, // Use new handler
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.drag | InteractiveFlag.pinchZoom,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: _mapStyles[_currentStyleIndex]['url']!,
                  userAgentPackageName: 'com.example.nahdat_aliraq',
                  maxZoom: 20,
                  tileProvider: CachedTileProvider(),
                  tileDisplay: const TileDisplay.fadeIn(
                    duration: Duration(milliseconds: 300),
                  ),
                ),
                // Parking Polygons (Squares)
                PolygonLayer(polygons: _buildPolygons()),
              ],
            ),
          ),

          // Gradient overlay for depth
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      (isDarkMode ? Colors.black : Colors.white).withValues(
                        alpha: 0.15,
                      ),
                      Colors.transparent,
                      Colors.transparent,
                      (isDarkMode ? Colors.black : Colors.white).withValues(
                        alpha: 0.3,
                      ),
                    ],
                    stops: const [0.0, 0.15, 0.75, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // 2. Header with glassmorphism
          _buildHeader(context,locations),

          // 3. Map Style Switcher
          Positioned(
            left: 16,
            top: 220,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: List.generate(_mapStyles.length, (index) {
                  final isSelected = _currentStyleIndex == index;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _currentStyleIndex = index);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF667EEA).withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? const Color(0xFF667EEA)
                                  : Colors.grey[300],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _mapStyles[index]['name']!,
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected
                                  ? const Color(0xFF667EEA)
                                  : Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),

          // 4. Zoom Controls (FIXED POSITION - TOP RIGHT)
          Positioned(
            top: 220, // Aligned with Style Switcher
            right: 16,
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

          // 5. Loading Indicator
          if (locationsState.isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.3),
                child: const Center(
                  child: CircularProgressIndicator(color: Color(0xFF667EEA)),
                ),
              ),
            ),

          // 6. Error Message
          if (locationsState.hasError)
            Positioned(
              bottom: 100,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error, color: Colors.red),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        //TODO
                        locationsState.error.toString(),
                        style: GoogleFonts.cairo(color: Colors.red[800]),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed:()=> ref.read(locationsProvider.notifier).refresh(),
                    ),
                  ],
                ),
              ),
            ),

          // 7. Bottom Detail Card (AnimatedPositioned)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutBack,
            bottom: _selectedLocation != null ? 16 : -400,
            left: 16,
            right: 16,
            child: _selectedLocation != null
                ? _buildDetailsCard(_selectedLocation!)
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  List<Polygon> _buildPolygons() {
    final locations=ref.read(locationsProvider).asData?.value ?? [];
    return locations
    // _parkingLocations
        .where((location) => _cachedPolygonPoints.containsKey(location.id))
        .expand((location) {
          final isSelected = _selectedLocation?.id == location.id;
          final color = _getStatusColor(location.status);
          final pointsList = _cachedPolygonPoints[location.id]!;

          return pointsList.map((points) {
            return Polygon(
              points: points,
              color: color.withValues(alpha: isSelected ? 0.6 : 0.3),
              borderColor: color,
              borderStrokeWidth: isSelected ? 3 : 2,
              isFilled: true,
            );
          });
        })
        .toList()
        .cast<Polygon>();
  }

  // Helper to handle tap on map to detect if inside polygon
  // Also supports "Proximity Click" to make selection easier
  void _handleMapTap(TapPosition tapPosition, LatLng point,) {
    final locations=ref.read(locationsProvider).asData?.value ??[];
    _closeDetailsCard(); // Default action

    // 1. Exact Polygon Check
    for (final location in locations) {
      if (location.latitude == null || location.longitude == null) continue;

      if (_cachedPolygonPoints.containsKey(location.id)) {
        final pointsList = _cachedPolygonPoints[location.id]!;
        for (final points in pointsList) {
          if (_isPointInPolygon(point, points)) {
            _onMarkerTap(location);
            return; // Exact match found, stop
          }
        }
      }
    }

    // 2. Proximity Check (Magnetic Selection)
    // If user clicked slightly outside, find nearest location within 100m
    ParkingLocation? closestLocation;
    double minDistance = 10000.0;
    final distance = const Distance();

    for (final location in locations) {
      if (location.latitude == null || location.longitude == null) continue;

      final locCenter = LatLng(location.latitude!, location.longitude!);
      final d = distance.as(LengthUnit.Meter, point, locCenter);

      // 100 meter tolerance radius is quite generous for "touching edge"
      if (d < 100 && d < minDistance) {
        minDistance = d;
        closestLocation = location;
      }
    }

    // Only select if within tolerance
    if (closestLocation != null) {
      _onMarkerTap(closestLocation);
    }
  }

  // Ray-casting algorithm to check if point is inside polygon
  bool _isPointInPolygon(LatLng point, List<LatLng> polygon) {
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

  Widget _buildHeader(BuildContext context, List<ParkingLocation> locations) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 200,
      child: Stack(
        children: [
          // Gradient header
          Container(
            height: 160,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF667EEA).withValues(alpha: 0.4),
                  blurRadius: 30,
                  offset: const Offset(0, 15),
                ),
              ],
            ),
            padding: const EdgeInsets.only(top: 50, left: 20, right: 20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // My Location button
                    _buildGlassButton(
                      icon: Icons.my_location_rounded,
                      onTap: () => _animatedMapMove(_centerBaghdad, 15),
                    ),

                    // Title
                    Column(
                      children: [
                        Text(
                          'خريطة المواقف',
                          style: GoogleFonts.cairo(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${locations?.length} موقع متاح',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.white70,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),

                    // Back button
                    _buildGlassButton(
                      icon: Icons.arrow_forward_rounded,
                      onTap: () {
                        context.go('/home');
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Search bar
          Positioned(
            bottom: 0,
            left: 24,
            right: 24,
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 25,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const SizedBox(width: 20),
                  Icon(Icons.search_rounded, color: Colors.grey[400]),
                  const Spacer(),
                  Text(
                    'ابحث عن موقف...',
                    style: GoogleFonts.cairo(
                      color: Colors.grey[400],
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard(ParkingLocation location) {
    final color = _getStatusColor(location.status);
    final occupancy = location.occupancyPercentage;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header row with close button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Close button
              GestureDetector(
                onTap: _closeDetailsCard,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 18, color: Colors.grey),
                ),
              ),
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${location.availableSpots} متاح',
                      style: GoogleFonts.cairo(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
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
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1A1A2E),
                      ),
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (location.rating != null) ...[
                          const Icon(
                            Icons.star_rounded,
                            color: Color(0xFFFFB800),
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${location.rating?.toStringAsFixed(1)} • ',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                        Text(
                          location.address,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Stats row
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  '💵',
                  location.hourlyRate ?? '0',
                  'دينار/ساعة',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard('🚗', '${location.totalSpots}', 'موقف'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  '✓',
                  '${location.availableSpots}',
                  'متاح',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Occupancy bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${occupancy.toStringAsFixed(0)}%',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    'نسبة الامتلاء',
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(3),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerRight,
                  widthFactor: occupancy / 100,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [color.withValues(alpha: 0.7), color],
                      ),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Action button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () {
                context.push('/detail',extra:location).then((_){
              ref.read(locationsProvider.notifier).refresh();

                });
              },
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Container(
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'عرض المواقف المتاحة',
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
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

  Widget _buildStatCard(String emoji, String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1A1A2E),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.cairo(fontSize: 10, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}
