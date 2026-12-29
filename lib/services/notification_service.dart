import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/event.dart';
import 'date_calculator.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin plugin =
      FlutterLocalNotificationsPlugin();
  void Function(int eventId)? onEventOpened;

  Future<void> initialize({void Function(int eventId)? onEventOpened}) async {
    this.onEventOpened = onEventOpened;
    if (kIsWeb) return;
    timezone_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localTimezone.identifier));

    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = int.tryParse(response.payload ?? '');
        if (id != null) this.onEventOpened?.call(id);
      },
    );

    await plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }

  Future<void> cancelForEvent(int eventId) async {
    if (kIsWeb) return;
    await plugin.cancel(id: eventId * 10);
    await plugin.cancel(id: eventId * 10 + 1);
  }

  Future<void> scheduleForEvent(FamilyEvent event) async {
    if (kIsWeb) return;
    if (event.id == null) {
      throw ArgumentError.value(event.id, 'event.id', 'must be saved first');
    }
    await cancelForEvent(event.id!);
    final options = switch (event.reminderChoice) {
      'before' => const [false],
      'both' => const [false, true],
      _ => const [true],
    };

    for (final onEventDay in options) {
      final id = event.id! * 10 + (onEventDay ? 1 : 0);
      final reminder = firstReminderDate(event, onEventDay: onEventDay);
      final scheduledDate = tz.TZDateTime(
        tz.local,
        reminder.year,
        reminder.month,
        reminder.day,
        reminder.hour,
        reminder.minute,
      );
      await plugin.zonedSchedule(
        id: id,
        title: 'Family event reminder',
        body: onEventDay
            ? 'Today is ${event.name}’s ${event.type.toLowerCase()}.'
            : 'Tomorrow is ${event.name}’s ${event.type.toLowerCase()}.',
        scheduledDate: scheduledDate,
        notificationDetails: _notificationDetails(event),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dateAndTime,
        payload: event.id.toString(),
      );
    }
  }

  NotificationDetails _notificationDetails(FamilyEvent event) {
    final photo = event.photoPath;
    final existingPhoto = photo != null && File(photo).existsSync();
    final androidDetails = AndroidNotificationDetails(
      'notifydesk_events',
      'Family event reminders',
      channelDescription: 'Yearly birthday and family event reminders',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: existingPhoto
          ? BigPictureStyleInformation(
              FilePathAndroidBitmap(photo),
              contentTitle: event.name,
              summaryText: event.type,
            )
          : null,
    );
    final iosDetails = DarwinNotificationDetails(
      attachments: existingPhoto ? [DarwinNotificationAttachment(photo)] : null,
    );
    return NotificationDetails(android: androidDetails, iOS: iosDetails);
  }
}
