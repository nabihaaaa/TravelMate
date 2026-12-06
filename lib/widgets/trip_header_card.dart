// File: trip_header_card.dart
// Purpose: Reusable header card showing a trip's name and details at the
// top of trip screens.
// Owner: Zoha.

import 'package:flutter/material.dart';

class TripHeaderCard extends StatelessWidget {
  const TripHeaderCard({
    super.key,
    required this.tripName,
    required this.dates,
    required this.icon,
    this.bottom,
  });

  final String tripName;
  final String dates;
  final IconData icon;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark
        ? scheme.onPrimaryContainer
        : const Color(0xFF91485D);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? scheme.primaryContainer : const Color(0xFFF9E5E7),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR TRIP',
                      style: TextStyle(
                        color: textColor,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tripName,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      dates,
                      style: TextStyle(color: textColor, fontSize: 15),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? scheme.surface : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: isDark ? scheme.primary : const Color(0xFFC15E76),
                ),
              ),
            ],
          ),
          if (bottom != null) ...[const SizedBox(height: 16), bottom!],
        ],
      ),
    );
  }
}
