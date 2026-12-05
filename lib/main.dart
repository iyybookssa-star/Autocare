/// Application entry point, startup initialization, and root `MaterialApp`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'data/app_database.dart';
import 'features/home/home_screen.dart';
import 'services/notification_service.dart';
import 'state/app_state.dart';

/// Bootstraps Flutter bindings, date formatting, notifications, SQLite, and [AppState].
///
/// Side effects: opens `autocare.db`, loads saved preferences, reschedules
/// local notifications, mounts [AutoCareApp], and requests Android 13+ notification permission.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  await NotificationService.instance.init();
  final db = await AppDatabase.open();
  final prefs = await SharedPreferences.getInstance();
  final state = AppState(db, prefs);
  await state.load();
  runApp(
    ChangeNotifierProvider.value(value: state, child: const AutoCareApp()),
  );
  // Request permission after runApp so the OS prompt attaches to the active activity.
  NotificationService.instance.requestPermission();
}

/// Root widget configuring Material 3 themes, English/Arabic locales, and [HomeScreen].
class AutoCareApp extends StatelessWidget {
  const AutoCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.select<AppState, Locale>((s) => s.locale);
    final themeMode = context.select<AppState, ThemeMode>((s) => s.themeMode);
    return MaterialApp(
      title: 'AutoCare',
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: themeMode,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: const HomeScreen(),
    );
  }
}
