import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'app.dart';
import 'services/event_database.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    await EventDatabase.instance.database;
    await NotificationService.instance.initialize(
      onEventOpened: AppNavigation.openEvent,
    );
  }
  final launchDetails = kIsWeb
      ? null
      : await NotificationService.instance.plugin
            .getNotificationAppLaunchDetails();
  final payload = launchDetails?.didNotificationLaunchApp == true
      ? launchDetails?.notificationResponse?.payload
      : null;
  runApp(NotifydeskApp(initialEventId: int.tryParse(payload ?? '')));
}
