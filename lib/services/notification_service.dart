import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;

class NotificationService {
  NotificationService();

  static const int hourlyReminderNotificationId = 1001;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
      macOS: DarwinInitializationSettings(),
    );

    await _plugin.initialize(settings: settings);
  }

  Future<bool> requestPermissions() async {
    final iOS = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final macOS = _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();

    final iOSResult = await iOS?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    final macOSResult = await macOS?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    if (iOSResult == null && macOSResult == null) {
      return true;
    }

    return (iOSResult ?? true) && (macOSResult ?? true);
  }

  Future<void> scheduleHourlyReminder() async {
    const androidDetails = AndroidNotificationDetails(
      'hourly_reminder_channel',
      'Hourly Work Reminder',
      channelDescription: 'Prompts for hourly work attendance check-ins',
      importance: Importance.high,
      priority: Priority.high,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    );

    await _plugin.periodicallyShow(
      id: hourlyReminderNotificationId,
      title: 'Work Register Check-in',
      body: 'Still at work? Open the app and confirm your status.',
      repeatInterval: RepeatInterval.hourly,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> cancelHourlyReminder() async {
    await _plugin.cancel(id: hourlyReminderNotificationId);
  }
}
