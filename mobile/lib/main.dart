import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:tandem/app.dart';
import 'package:tandem/core/di/app_dependencies.dart';
import 'package:tandem/core/di/app_providers.dart';
import 'package:tandem/core/notifications/push_registration.dart';
import 'package:tandem/core/storage/settings_store.dart';

import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

final _local = FlutterLocalNotificationsPlugin();
Future<void> initForegroundPush() async {
  await _local.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    ),
  );
  await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
    alert: true,
    badge: true,
    sound: true,
  );
  FirebaseMessaging.onMessage.listen((m) {
    final n = m.notification;
    if (n == null || !Platform.isAndroid) return;
    _local.show(
      id: m.hashCode,
      title: n.title,
      body: n.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'default',
          'General',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Push needs google-services.json: build with --dart-define=PUSH_ENABLED=true.
  if (pushEnabled) {
    await Firebase.initializeApp();
    await initForegroundPush();
  }
  // The settings are read before the first frame, so the language is right at once.
  final settings = await SharedPreferencesSettingsStore().load();
  final dependencies = AppDependencies(initialSettings: settings);
  runApp(AppProviders(dependencies: dependencies, child: const TandemApp()));
}
