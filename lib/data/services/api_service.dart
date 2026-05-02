import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/constants.dart';
import '../models/api_models.dart';
import '../models/notification_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  final _storage = FlutterSecureStorage();
  // Mock data removed per request to use real API endpoint

  Future<List<AppNotification>> getNotifications() async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final url = Uri.parse('${ApiConstants.baseUrl}/notifications');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      final List<dynamic> data = jsonResponse['data'];
      return data.map((json) => AppNotification.fromJson(json)).toList();
    } else {
      debugPrint(
        'Notification Error: ${response.statusCode} - ${response.body}',
      );
      throw Exception('Failed to load notifications: ${response.statusCode}');
    }
  }

  Future<void> markAsRead(String id) async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final url = Uri.parse('${ApiConstants.baseUrl}/notifications/$id/read');
    await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
  }

  Future<void> markAllAsRead() async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final url = Uri.parse('${ApiConstants.baseUrl}/notifications/read-all');
    await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );
  }

  // Helper method for unread count is tricky because it's synchronous in UI usually.
  // We should rely on fetching notifications to update count.
  // Removing getUnreadCount and relying on state management in UI.

  Future<String?> getToken() async {
    return await _storage.read(key: 'token');
  }

  Future<void> saveToken(String token) async {
    await _storage.write(key: 'token', value: token);
  }

  Future<void> saveUser(User user) async {
    await _storage.write(key: 'user_name', value: user.username);
    await _storage.write(key: 'user_phone', value: user.phoneNumber);
    await _storage.write(key: 'user_id', value: user.id);
  }

  Future<Map<String, String>> getUser() async {
    return {
      'name': await _storage.read(key: 'user_name') ?? 'مستخدم',
      'phone': await _storage.read(key: 'user_phone') ?? '',
      'id': await _storage.read(key: 'user_id') ?? '',
    };
  }

  Future<void> logout() async {
    await _storage.delete(key: 'token');
    await _storage.delete(key: 'user_name');
    await _storage.delete(key: 'user_phone');
    await _storage.delete(key: 'user_id');
  }

  Future<void> updateProfile(String name, String phone) async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    // Optimistically update local storage
    await _storage.write(key: 'user_name', value: name);
    await _storage.write(key: 'user_phone', value: phone);

    // If backend has an endpoint, call it here. using a dummy delay to simulate network
    await Future.delayed(const Duration(milliseconds: 500));
    // Implementation for real backend:
    /*
    final url = Uri.parse('${ApiConstants.baseUrl}/users/profile');
    final response = await http.patch(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'username': name,
        'phoneNumber': phone,
      }),
    );
    if (response.statusCode != 200) {
       throw Exception('Failed to update profile');
    }
    */
  }

  Future<User> fetchUserProfile() async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final url = Uri.parse('${ApiConstants.baseUrl}/users/profile');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      final user = User.fromJson(jsonResponse['data'] ?? jsonResponse);
      await saveUser(user); // Sync local storage
      return user;
    } else {
      throw Exception('Failed to load profile');
    }
  }

  Future<LoginResponse> login(String phoneNumber, String password) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/auth/login');
    try {
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'phoneNumber': phoneNumber,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        final loginResponse = LoginResponse.fromJson(jsonResponse);
        await saveToken(loginResponse.token);
        await saveUser(loginResponse.user);
        return loginResponse;
      } else {
        String message = 'Login failed';
        try {
          final error = jsonDecode(response.body);
          message = error['message'] ?? message;
        } catch (_) {
          message = 'Server Error: ${response.statusCode}';
        }
        throw Exception(message);
      }
    } catch (e) {
      throw Exception('Connection Error: $e');
    }
  }

  Future<LoginResponse> signup(
    String username,
    String phoneNumber,
    String password,
  ) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/auth/register');
    try {
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': username,
              'phoneNumber': phoneNumber,
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 201 || response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        final loginResponse = LoginResponse.fromJson(jsonResponse);
        await saveToken(loginResponse.token);
        await saveUser(loginResponse.user);
        return loginResponse;
      } else {
        String message = 'Signup failed';
        try {
          final error = jsonDecode(response.body);
          message = error['message'] ?? message;
        } catch (_) {
          message = 'Server Error: ${response.statusCode}';
        }
        throw Exception(message);
      }
    } catch (e) {
      throw Exception('Connection Error: $e');
    }
  }

  Future<List<ParkingLocation>> getLocations() async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');
    final url = Uri.parse('${ApiConstants.baseUrl}/locations');

    final response = await http.get(url);

    if (response.statusCode == 200) {
      print('response: $response');
      final jsonResponse = jsonDecode(response.body);
      print('json Response :$jsonResponse');
      final List<dynamic> data = jsonResponse['data'];
      return data.map((json) => ParkingLocation.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load locations');
    }
  }

  Future<Booking> createBooking(
    String spotNumber,
    String locationId,
    int durationHours,
    String paymentMethod, {
    String? vehicleNumber,
  }) async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final url = Uri.parse('${ApiConstants.baseUrl}/bookings');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'spotNumber': spotNumber,
        'locationId': locationId,
        'durationHours': durationHours,
        'paymentMethod': paymentMethod,
        'vehicleNumber': vehicleNumber,
      }),
    );

    // Debug Log
    debugPrint(
      '🚀 Sending Booking Request: Spot: "$spotNumber" | Location: "$locationId" | Method: "$paymentMethod"',
    );
    debugPrint(
      '   Body: ${jsonEncode({'spotNumber': spotNumber, 'locationId': locationId, 'durationHours': durationHours, 'paymentMethod': paymentMethod, 'vehicleNumber': vehicleNumber})}',
    );

    if (response.statusCode == 201) {
      final jsonResponse = jsonDecode(response.body);
      return Booking.fromJson(jsonResponse['data']);
    } else {
      // Enhanced Error Logging
      String message = 'Failed to create booking';
      try {
        final error = jsonDecode(response.body);
        message = error['message'] ?? message;
        // If message is generic, append status for context
        if (message == 'Failed to create booking') {
          message += ' (Status: ${response.statusCode})';
        }
      } catch (_) {
        // Fallback for non-JSON errors (e.g. HTML 500 page)
        message = 'Server Error (${response.statusCode}): ${response.body}';
      }
      throw Exception(message);
    }
  }

  Future<List<Booking>> getUserBookings() async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final url = Uri.parse('${ApiConstants.baseUrl}/bookings');
    final response = await http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      final List<dynamic> data = jsonResponse['data'];
      return data.map((json) => Booking.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load bookings');
    }
  }

  Future<void> extendBooking(
    String bookingId,
    int additionalHours,
    String paymentMethod,
  ) async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final url = Uri.parse('${ApiConstants.baseUrl}/bookings/$bookingId/extend');
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'additionalHours': additionalHours,
        'paymentMethod': paymentMethod,
      }),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to extend booking');
    }
  }

  Future<void> sendOtp(String phoneNumber) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/otp/send');
    final response = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'phoneNumber': phoneNumber}),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      String message = 'فشل إرسال رمز التحقق';
      try {
        final error = jsonDecode(response.body);
        message = error['message'] ?? message;
      } catch (_) {}
      throw Exception(message);
    }
  }

  Future<void> verifyOtp(String phoneNumber, String otpCode) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/otp/verify');
    final response = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'phoneNumber': phoneNumber, 'otpCode': otpCode}),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      String message = 'رمز التحقق غير صحيح';
      try {
        final error = jsonDecode(response.body);
        message = error['message'] ?? message;
      } catch (_) {}
      throw Exception(message);
    }
  }

  Future<void> resendOtp(String phoneNumber) async {
    final url = Uri.parse('${ApiConstants.baseUrl}/otp/resend');
    final response = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'phoneNumber': phoneNumber}),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      String message = 'فشل إعادة إرسال رمز التحقق';
      try {
        final error = jsonDecode(response.body);
        message = error['message'] ?? message;
      } catch (_) {}
      throw Exception(message);
    }
  }
}
