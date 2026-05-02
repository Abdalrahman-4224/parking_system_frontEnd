import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../data/models/api_models.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings();

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);

    // Request Permissions (Android 13+)
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  Future<void> scheduleBookingNotifications(Booking booking) async {
    try {
      final endTime = DateTime.parse(booking.endTime);
      final warningTime = endTime.subtract(const Duration(minutes: 5));

      // Notification ID base (using hash of booking ID to keep it unique but consistent)
      final int idBase = booking.id.hashCode;

      // 1. Warning Notification (5 mins before)
      if (warningTime.isAfter(DateTime.now())) {
        await flutterLocalNotificationsPlugin.zonedSchedule(
          idBase + 1,
          '⚠️ تنبيه: اقترب انتهاء الوقت',
          'باقي 5 دقائق على انتهاء حجز الموقف ${booking.spotNumber}. مدد الوقت الآن لتجنب الغرامة.',
          tz.TZDateTime.from(warningTime, tz.local),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'parking_alerts',
              'Parking Alerts',
              channelDescription: 'Notifications for parking expiration',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }

      // 2. Expiration Notification (At exact time)
      if (endTime.isAfter(DateTime.now())) {
        await flutterLocalNotificationsPlugin.zonedSchedule(
          idBase + 2,
          '⛔ انتهى وقت الحجز',
          'لقد انتهى وقت حجز الموقف ${booking.spotNumber}. الرجاء تحريك السيارة فوراً أو تمديد الحجز لتجنب المخالفات المرورية.',
          tz.TZDateTime.from(endTime, tz.local),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'parking_alerts',
              'Parking Alerts',
              channelDescription: 'Notifications for parking expiration',
              importance: Importance.max,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (e) {
      debugPrint('Error scheduling notifications: $e');
    }
  }

  Future<void> cancelNotifications(Booking booking) async {
    final int idBase = booking.id.hashCode;
    await flutterLocalNotificationsPlugin.cancel(idBase + 1);
    await flutterLocalNotificationsPlugin.cancel(idBase + 2);
  }
}
