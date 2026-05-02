import 'package:latlong2/latlong.dart';

/// This file stores the static polygon coordinates for parking locations.
/// Keys match the Location IDs coming from the Backend/Database.
class ParkingShapes {
  static final Map<String, List<LatLng>> polygons = {
    // Al Rubei Street Parking (Example)
    // Note: This ID must match your DB to appear automatically.
    // If not, the 'default' square will appear around the DB lat/long.
    'al_rubei_id_placeholder': [
      const LatLng(33.319618, 44.445465),
      const LatLng(33.319384, 44.445701),
      const LatLng(33.328387, 44.455600),
      const LatLng(33.328625, 44.455441),
    ],
    'yarmouk_4_streets': [
      const LatLng(33.30444562101563, 44.33408040453821),
      const LatLng(33.30394784614519, 44.33405616539446),
      const LatLng(33.30345006843359, 44.334398976135645),
      const LatLng(33.30274026036918, 44.33523166925838),
      const LatLng(33.29219236669796, 44.34884143591606),
      const LatLng(33.29251971284218, 44.349113132826886),
      const LatLng(33.297416987570955, 44.34279349119586),
      const LatLng(33.300945585210286, 44.338329764167526),
      const LatLng(33.30371567596252, 44.33476204290329),
      const LatLng(33.30437599507525, 44.33453754097434),
      const LatLng(33.30444562101563, 44.33408040453821),
    ],
    'mansour_14_ramadan': [
      const LatLng(33.30513291855422, 44.34123073525029),
      const LatLng(33.31494542432783, 44.33810556476726),
      const LatLng(33.31821550598056, 44.33829946265544),
      const LatLng(33.315291197894865, 44.364905176459814),
      const LatLng(33.31575740643383, 44.364905176459814),
      const LatLng(33.31850553795981, 44.338361134664154),
      const LatLng(33.32465745017937, 44.33864403694065),
      const LatLng(33.324645182818145, 44.33821827606303),
      const LatLng(33.3149098225812, 44.33782127843847),
      const LatLng(33.30495631571122, 44.34096110870314),
      const LatLng(33.30513291855422, 44.34123073525029),
    ],
    'hai_al_jamia_al_rabie': [
      const LatLng(33.29270038395629, 44.323375761527615),
      const LatLng(33.29347764857464, 44.32340682105732),
      const LatLng(33.33585975368311, 44.32507552504035),
      const LatLng(33.35041238771049, 44.332354131721814),
      const LatLng(33.35447536591376, 44.333576793746545),
      const LatLng(33.358774079406516, 44.33458887560138),
      const LatLng(33.35884960286454, 44.33425471140487),
      const LatLng(33.357549276789214, 44.33382226362011),
      const LatLng(33.3552195151627, 44.33311165890379),
      const LatLng(33.35419540497385, 44.33300699994925),
      const LatLng(33.3515289266729, 44.332154739556216),
      const LatLng(33.34780071999063, 44.330569834211786),
      const LatLng(33.34419725278592, 44.32870831884037),
      const LatLng(33.34107940013742, 44.327227249211404),
      const LatLng(33.33765678614094, 44.325507776848696),
      const LatLng(33.335870488764144, 44.32465552232111),
      const LatLng(33.292674933515556, 44.32304068555919),
      const LatLng(33.29270038395629, 44.323375761527615),
    ],
  };

  /// Returns a square polygon around a center point if no specific shape is defined
  static List<LatLng> getShapeForLocation(String id, LatLng center) {
    if (polygons.containsKey(id)) {
      return polygons[id]!;
    }

    // Default: Generate a roughly 100x100m square around the center
    // 0.001 degrees is roughly 111 meters.
    final double offset = 0.0005;
    return [
      LatLng(center.latitude + offset, center.longitude + offset),
      LatLng(center.latitude + offset, center.longitude - offset),
      LatLng(center.latitude - offset, center.longitude - offset),
      LatLng(center.latitude - offset, center.longitude + offset),
    ];
  }
}
