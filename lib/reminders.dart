import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// The daily wird reminder: one local notification a day at the time the
/// reader picks, and a tap that opens the wird.
class Reminders {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static const String channelId = 'wird_reminder';
  static const int _id = 7001;
  static bool _inited = false;
  static final ValueNotifier<bool> enabled = ValueNotifier(false);

  static Future<void> init({void Function(String? payload)? onTap}) async {
    if (_inited) return;
    _inited = true;
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher_monochrome'),
    );
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) => onTap?.call(response.payload),
    );
    await _android()?.createNotificationChannel(const AndroidNotificationChannel(
      channelId,
      'تذكير الورد',
      description: 'تذكير يومي بورد الختمة',
      importance: Importance.defaultImportance,
    ));
  }

  static AndroidFlutterLocalNotificationsPlugin? _android() =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Asks the system for the notification permission (Android 13+).
  static Future<bool> requestPermission() async {
    final ok = await _android()?.requestNotificationsPermission() ?? false;
    enabled.value = ok;
    return ok;
  }

  static Future<bool> hasPermission() async {
    final ok = await _android()?.areNotificationsEnabled() ?? false;
    enabled.value = ok;
    return ok;
  }

  /// One notification a day at [hour]:[minute]. Inexact on purpose: a wird
  /// reminder does not need an exact alarm, and inexact needs no extra
  /// permission on Android 12+.
  static Future<void> scheduleDaily(int hour, int minute) async {
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: _id,
      title: 'ورد اليوم',
      body: 'افتح المصحف واقرأ ورد النهاردة — صفحة واحدة تكفي تبدأ.',
      scheduledDate: when,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'تذكير الورد',
          channelDescription: 'تذكير يومي بورد الختمة',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'wird',
    );
  }

  static Future<void> cancel() => _plugin.cancel(id: _id);
}
