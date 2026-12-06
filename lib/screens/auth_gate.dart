
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/trip_service.dart';
import 'login_screen.dart';
import 'main_shell.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.instance.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Unable to check your sign-in status.'),
            ),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          TripService.instance.clearUserData();
          return const LoginScreen();
        }

        return _UserDataLoader(
          key: ValueKey(user.uid),
        );
      },
    );
  }
}

// Load the authenticated user's saved data before opening the app.
class _UserDataLoader extends StatefulWidget {
  const _UserDataLoader({super.key});

  @override
  State<_UserDataLoader> createState() => _UserDataLoaderState();
}

class _UserDataLoaderState extends State<_UserDataLoader> {
  late Future<void> _loadData;

  @override
  void initState() {
    super.initState();
    _loadData = _initializeUserData();
  }

  Future<void> _initializeUserData() async {
    final service = TripService.instance;
    final uid = FirebaseAuth.instance.currentUser?.uid;

    await service.loadAllData();

    final hasLegacyData = await service.hasLegacyData();

    if (!mounted ||
        FirebaseAuth.instance.currentUser?.uid != uid ||
        !hasLegacyData) {
      return;
    }

    final shouldMigrate = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Import Saved Data'),
        content: const Text(
          'TravelMate found previously saved data on this device. '
          'If this data belongs to you, you can import it into '
          'your Firebase account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Import My Data'),
          ),
        ],
      ),
    );

    if (shouldMigrate == true &&
        mounted &&
        FirebaseAuth.instance.currentUser?.uid == uid) {
      await service.migrateLocalData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadData,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Unable to load your saved data.\n\n${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _loadData = _initializeUserData();
                      });
                    },
                    child: const Text('Retry'),
                  ),
                  TextButton(
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                    },
                    child: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
          );
        }

        return const MainShell();
      },
    );
  }
}
