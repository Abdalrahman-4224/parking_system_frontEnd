import 'dart:convert';

class User {
  final String id;
  final String username;
  final String phoneNumber;

  User({required this.id, required this.username, required this.phoneNumber});

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      username: json['username'],
      phoneNumber: json['phoneNumber'],
    );
  }
}

class LoginResponse {
  final User user;
  final String token;

  LoginResponse({required this.user, required this.token});

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      user: User.fromJson(json['data']['user']),
      token: json['data']['token'],
    );
  }
}

class ParkingSpot {
  final String id;
  final String spotNumber;
  final String status;
  final String hourlyRate;

  ParkingSpot({
    required this.id,
    required this.spotNumber,
    required this.status,
    required this.hourlyRate,
  });

  factory ParkingSpot.fromJson(Map<String, dynamic> json) {
    return ParkingSpot(
      id: json['id'],
      spotNumber: json['spotNumber'],
      status: json['status'],
      hourlyRate: json['hourlyRate'],
    );
  }
}

class ParkingLocation {
  final String id;
  final String name;
  final String address;
  final int totalSpots;
  final int availableSpots;
  final double? latitude;
  final double? longitude;
  final double? rating;
  final String? hourlyRate;
  final List<ParkingSpot>? spots;
  final Map<String, dynamic>? geoJson;
  final Map<String, dynamic>? zoneGeoJson; // NEW field for explicit Zone layer
  final String? debugKeys;

  ParkingLocation({
    required this.id,
    required this.name,
    required this.address,
    required this.totalSpots,
    required this.availableSpots,
    this.latitude,
    this.longitude,
    this.rating,
    this.hourlyRate,
    this.spots,
    this.geoJson,
    this.zoneGeoJson,
    this.debugKeys,
  });

  // Calculate occupancy percentage
  double get occupancyPercentage {
    if (totalSpots == 0) return 0;
    return ((totalSpots - availableSpots) / totalSpots) * 100;
  }

  // Get status based on available spots
  String get status {
    if (availableSpots == 0) return 'full';
    if (availableSpots <= 10) return 'limited';
    if (availableSpots <= totalSpots * 0.3) return 'moderate';
    return 'available';
  }

  factory ParkingLocation.fromJson(Map<String, dynamic> json) {
    var spotsList = json['spots'] as List?;
    List<ParkingSpot>? parsedSpots;
    if (spotsList != null) {
      parsedSpots = spotsList.map((i) => ParkingSpot.fromJson(i)).toList();
    }

    return ParkingLocation(
      id: json['id'],
      name: json['name'],
      address: json['address'],
      totalSpots: json['totalSpots'] ?? 0,
      availableSpots: json['availableSpots'] ?? 0,
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
      rating: _parseDouble(json['rating']),
      hourlyRate: _parseHourlyRate(json['hourlyRate']),
      spots: parsedSpots,
      geoJson: _parseGeoJson(json['geoJson']),
      zoneGeoJson: _parseGeoJson(json['zoneGeoJson']),
      debugKeys: json.keys.join(', '),
    );
  }

  static String? _parseHourlyRate(dynamic value) {
    return '1000'; // Force standardize to 1000 IQD per request
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static Map<String, dynamic>? _parseGeoJson(dynamic data) {
    if (data == null) return null;
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    if (data is String) {
      try {
        final decoded = json.decode(data);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (e) {
        return null; // Silent failure in prod
      }
    }
    return null;
  }
}

class Booking {
  final String id;
  final String spotNumber;
  final String startTime;
  final String endTime;
  final String totalAmount;
  final String status;
  final String? vehicleNumber;

  Booking({
    required this.id,
    required this.spotNumber,
    required this.startTime,
    required this.endTime,
    required this.totalAmount,
    required this.status,
    this.vehicleNumber,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'],
      spotNumber: json['spot']['spotNumber'], // Access nested spot object
      startTime: json['startTime'],
      endTime: json['endTime'],
      totalAmount: json['totalAmount'],
      status: json['bookingStatus'],
      vehicleNumber: json['vehicleNumber'],
    );
  }
}
