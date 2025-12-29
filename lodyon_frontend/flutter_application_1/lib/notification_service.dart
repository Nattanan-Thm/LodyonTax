import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final _notifications = FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    final android = AndroidInitializationSettings('@mipmap/ic_launcher');
    final ios = DarwinInitializationSettings();

    await _notifications.initialize(
      InitializationSettings(android: android, iOS: ios),
    );

    tz.initializeTimeZones(); // ใช้สำหรับ schedule
  }

  // ใช้แจ้งเตือนทันที (กดปุ่ม)
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    await _notifications.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'default_channel',
          'ทั่วไป',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  // แจ้งเตือนแบบตั้งเวลา (ครั้งเดียว)
  static Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    await _notifications.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(scheduledTime, tz.local),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'scheduled_channel',
          'แจ้งเตือนอัตโนมัติ',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  // ✅ แจ้งเตือนซ้ำทุกวันเวลา 10:00
  static Future<void> scheduleDailyReminder() async {
    final now = tz.TZDateTime.now(tz.local);
    final next10AM = tz.TZDateTime(tz.local, now.year, now.month, now.day, 10);
    final scheduledTime =
        now.isBefore(next10AM) ? next10AM : next10AM.add(Duration(days: 1));

    await _notifications.zonedSchedule(
      100,
      'อย่าลืมใช้สิทธิ์ลดหย่อนภาษี',
      'คุณยังใช้สิทธิ์ไม่ครบ รีบตรวจสอบเลย!',
      scheduledTime,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_channel',
          'แจ้งเตือนประจำวัน',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      matchDateTimeComponents:
          DateTimeComponents.time, // ✅ ทำให้แจ้งทุกวันเวลาเดิม
      androidAllowWhileIdle: true,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}
