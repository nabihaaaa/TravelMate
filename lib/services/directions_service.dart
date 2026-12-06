// File: directions_service.dart
// Purpose: Requests a route between two points from the Google Routes API
// (HTTP request) and returns the path, distance and travel time.
// Owner: Nabiha.

import 'dart:async';
import 'dart:convert';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../config/secrets.dart';

class RouteResult {
  final List<LatLng> points;
  final int distanceMeters;
  final Duration duration;

  RouteResult({
    required this.points,
    required this.distanceMeters,
    required this.duration,
  });
}

class DirectionsService {
  Future<RouteResult> getRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final url = Uri.parse(
      'https://routes.googleapis.com/directions/v2:computeRoutes',
    );

    try {
      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': routesApiKey,
              'X-Goog-FieldMask':
                  'routes.distanceMeters,routes.duration,'
                  'routes.polyline.encodedPolyline',
            },
            body: jsonEncode({
              'origin': {
                'location': {
                  'latLng': {
                    'latitude': origin.latitude,
                    'longitude': origin.longitude,
                  },
                },
              },
              'destination': {
                'location': {
                  'latLng': {
                    'latitude': destination.latitude,
                    'longitude': destination.longitude,
                  },
                },
              },
              'travelMode': 'DRIVE',
              'units': 'METRIC',
            }),
          )
          .timeout(const Duration(seconds: 20));

      // Check whether Google returned an error.
      if (response.statusCode != 200) {
        String message = 'Google could not calculate this route.';

        try {
          final errorData = jsonDecode(response.body);
          message = errorData['error']?['message'] ?? message;
        } catch (_) {
          // Keep the default message if the error response is unreadable.
        }

        throw Exception(message);
      }

      // Decode Google's response.
      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        throw const FormatException('Unexpected response from Google.');
      }

      final routes = data['routes'];

      if (routes is! List || routes.isEmpty) {
        throw Exception('No route was found between these locations.');
      }

      final route = routes.first;

      if (route is! Map<String, dynamic>) {
        throw const FormatException('Invalid route information.');
      }

      final polyline = route['polyline'];
      final encodedPolyline = polyline is Map
          ? polyline['encodedPolyline']
          : null;

      if (encodedPolyline is! String || encodedPolyline.isEmpty) {
        throw const FormatException('Route information is incomplete.');
      }

      final points = _decodePolyline(encodedPolyline);

      if (points.isEmpty) {
        throw const FormatException('Could not read the route coordinates.');
      }

      final distance = route['distanceMeters'];
      final durationText = route['duration'];

      if (distance is! num || durationText is! String) {
        throw const FormatException('Distance or travel time is unavailable.');
      }

      final seconds = double.tryParse(durationText.replaceAll('s', ''));

      if (seconds == null || seconds < 0) {
        throw const FormatException('Invalid travel time received.');
      }

      return RouteResult(
        points: points,
        distanceMeters: distance.round(),
        duration: Duration(seconds: seconds.round()),
      );
    } on TimeoutException {
      throw Exception(
        'The request took too long. Please check your connection and try again.',
      );
    } on http.ClientException {
      throw Exception(
        'Unable to connect to Google Maps. Please check your internet connection.',
      );
    } on FormatException catch (error) {
      throw Exception('Invalid route response: ${error.message}');
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    final points = <LatLng>[];

    int index = 0;
    int latitude = 0;
    int longitude = 0;

    while (index < encoded.length) {
      int result = 0;
      int shift = 0;
      int byte;

      do {
        if (index >= encoded.length) {
          throw const FormatException('Invalid route coordinates.');
        }

        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);

      final latitudeChange = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

      latitude += latitudeChange;

      result = 0;
      shift = 0;

      do {
        if (index >= encoded.length) {
          throw const FormatException('Invalid route coordinates.');
        }

        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1f) << shift;
        shift += 5;
      } while (byte >= 0x20);

      final longitudeChange = (result & 1) != 0
          ? ~(result >> 1)
          : (result >> 1);

      longitude += longitudeChange;

      points.add(LatLng(latitude / 100000.0, longitude / 100000.0));
    }

    return points;
  }
}
