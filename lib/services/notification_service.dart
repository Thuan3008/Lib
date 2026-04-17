// lib/services/notification_service.dart

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    // Đặt timezone Việt Nam
    tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Xin quyền trên Android 13+
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  void _onNotificationTap(NotificationResponse response) {
    // Có thể navigate đến màn hình chi tiết nếu cần
  }

  /// Lên lịch thông báo cho một todo tại thời điểm scheduledTime
  Future<void> scheduleNotification({
    required String todoId,
    required String title,
    required String description,
    required DateTime scheduledTime,
  }) async {
    await init();

    // Dùng hashCode của todoId làm notification id (int)
    final notifId = todoId.hashCode.abs() % 100000;

    // Huỷ notification cũ nếu có
    await _plugin.cancel(notifId);

    // Không lên lịch nếu thời gian đã qua
    if (scheduledTime.isBefore(DateTime.now())) return;

    final tzTime = tz.TZDateTime.from(scheduledTime, tz.local);

    const androidDetails = AndroidNotificationDetails(
      'todo_scheduled_channel',
      'Nhắc nhở công việc',
      channelDescription: 'Thông báo khi đến giờ thực hiện công việc',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(''),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.zonedSchedule(
      notifId,
      '⏰ Đến giờ: $title',
      description.isNotEmpty ? description : 'Đây là lúc thực hiện công việc này!',
      tzTime,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Huỷ notification của một todo
  Future<void> cancelNotification(String todoId) async {
    await init();
    final notifId = todoId.hashCode.abs() % 100000;
    await _plugin.cancel(notifId);
  }

  /// Huỷ tất cả notifications
  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }

  /// Hiển thị notification ngay lập tức (dùng để test)
  Future<void> showNow({required String title, required String body}) async {
    await init();
    const androidDetails = AndroidNotificationDetails(
      'todo_scheduled_channel',
      'Nhắc nhở công việc',
      importance: Importance.max,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);
    await _plugin.show(99999, title, body, details);
  }
}
