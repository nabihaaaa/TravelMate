// File: app_drawer.dart
// Purpose: Navigation drawer that links to the main screens and settings.
// Owner: Zoha.

import 'package:flutter/material.dart';

import '../models/trip.dart';
import '../routes.dart';
import '../screens/safety_screen.dart';

// Side menu. Trip links appear only when a trip is provided.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, this.trip, this.onReturn});

  final Trip? trip;
  final VoidCallback? onReturn; // refreshes the screen after coming back

  Future<void> _open(BuildContext context, String route) async {
    final navigator = Navigator.of(context);
    navigator.pop(); // close the menu
    await navigator.pushNamed(route, arguments: trip);
    onReturn?.call();
  }

  Future<void> _openSafety(BuildContext context) async {
    final navigator = Navigator.of(context);
    final selectedTrip = trip!;
    navigator.pop();
    await navigator.push(
      MaterialPageRoute(builder: (_) => SafetyScreen(trip: selectedTrip)),
    );
    onReturn?.call();
  }

  Widget _item(IconData icon, String label, VoidCallback onTap) {
    return ListTile(leading: Icon(icon), title: Text(label), onTap: onTap);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                trip?.name ?? 'TravelMate',

                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            _item(Icons.home, 'Home', () {
              Navigator.of(context)
                ..pop()
                ..popUntil((route) => route.isFirst);
            }),
            if (trip != null) ...[
              const Divider(),
              _item(
                Icons.event_note,
                'Itinerary',
                () => _open(context, Routes.itinerary),
              ),
              _item(
                Icons.map,
                'Places & Map',
                () => _open(context, Routes.places),
              ),
              _item(
                Icons.luggage,
                'Packing',
                () => _open(context, Routes.packing),
              ),
              _item(
                Icons.attach_money,
                'Expenses',
                () => _open(context, Routes.expenses),
              ),
              _item(
                Icons.health_and_safety_outlined,
                'Travel Safety',
                () => _openSafety(context),
              ),
            ],
            const Divider(),
            _item(
              Icons.settings,
              'Settings',
              () => _open(context, Routes.settings),
            ),
          ],
        ),
      ),
    );
  }
}
