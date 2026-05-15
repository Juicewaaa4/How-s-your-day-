import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/day_entry.dart';
import 'services/storage_service.dart';
import 'services/notification_service.dart';
import 'services/theme_service.dart';

import 'widgets/auth_wrapper.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize Hive
  await Hive.initFlutter();
  Hive.registerAdapter(DayEntryAdapter());
  await StorageService.init();

  // Initialize notifications
  await NotificationService.init();

  runApp(const PixelDayApp());
}

class PixelDayApp extends StatelessWidget {
  const PixelDayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.instance.themeNotifier,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'How\'s your day?',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: mode,
          home: const AuthWrapper(),
        );
      },
    );
  }
}
