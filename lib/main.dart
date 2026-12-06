// File: main.dart
// Purpose: Starts the app: sets up Firebase, loads saved data, theme and
// notifications, then opens the first screen.
// Owner: Shared – maintained by the team.

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'routes.dart';
import 'services/trip_service.dart';
import 'services/theme_service.dart';
import 'services/notification_service.dart';
import 'package:flutter/foundation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase before any authentication features are used.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Load saved trip information.
  await TripService.instance.loadAllData();

  // Load the user's saved theme preference.
  await ThemeService.loadTheme();

  // Initialize local notifications.
// Local notifications are only initialized on Android and iOS.
if (!kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
     defaultTargetPlatform == TargetPlatform.iOS)) {
  await NotificationService.instance.initialize();
}
  // Start TravelMate.
  runApp(const MyApp());
}

// One place for the app's shared look.
ThemeData _buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: Colors.pink,
    brightness: brightness,
  );

  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    // Coloured top bar on every screen, with the title on the left.
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scheme.inversePrimary,
      foregroundColor: scheme.onSurface,
      scrolledUnderElevation: 0,
    ),
    // Solid pink buttons in popups, such as Add, Save and Delete.
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFC15E76),
        foregroundColor: Colors.white,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: const StadiumBorder(),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeService.themeMode,
      builder: (context, currentTheme, child) {
        return MaterialApp(
          title: 'TravelMate',
          debugShowCheckedModeBanner: false,

          // Light and dark themes share the same top bar and button style.
          theme: _buildTheme(Brightness.light),
          darkTheme: _buildTheme(Brightness.dark),

          // Theme selected by the user.
          themeMode: currentTheme,

          initialRoute: Routes.home,
          onGenerateRoute: Routes.generate,
        );
      },
    );
  }
}
