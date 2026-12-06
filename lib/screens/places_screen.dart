// File: places_screen.dart
// Purpose: Shows saved places on a Google Map and in a list; users can add
// places by address (geocoding), delete them and get directions.
// Owner: Nabiha (originally Firdous).

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart'; //allows conversion from address to coordinates
//geocoding imports and usage learned from: https://pub.dev/packages/geocoding

import '../models/place.dart';
import '../models/trip.dart';
import '../services/trip_service.dart';
import '../widgets/app_drawer.dart';
import 'parking_screen.dart';
import '../services/directions_service.dart';

class PlacesScreen extends StatefulWidget {
  const PlacesScreen({super.key, required this.trip});

  final Trip trip;

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  final TripService _service = TripService.instance;
  final Geocoding geocoding = Geocoding(); //geocoding import
  final DirectionsService _directionsService = DirectionsService();

  //for directions service, to get route between two places. learned from:
  Place? _startPlace;
  Place? _destinationPlace;
  RouteResult? _routeResult;
  GoogleMapController? _mapController;

  bool _saving = false;
  final Map<int, LatLng> _itineraryCoordinates =
      {}; //store coordinates of itinerary items for directions
  bool _calculatingRoute = false;
  String _searchQuery = '';

  static const Color _pink = Color(0xFFC15E76);
  static const Color _darkPink = Color(0xFF91485D);

  // Colours that change with the theme (light mode keeps the original look).
  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  ColorScheme get _scheme => Theme.of(context).colorScheme;
  Color get _background => _isDark ? _scheme.surface : const Color(0xFFFFF8F7);
  Color get _cardColor => _isDark ? _scheme.surfaceContainerHigh : Colors.white;
  Color get _borderColor =>
      _isDark ? _scheme.outlineVariant : const Color(0xFFF0DCDD);
  Color get _mutedText => _isDark ? _scheme.onSurfaceVariant : Colors.black54;
  Color get _iconBoxColor =>
      _isDark ? _scheme.primaryContainer : const Color(0xFFFFE5E8);
  Color get _iconColor => _isDark ? _scheme.onPrimaryContainer : _darkPink;

  @override
  void initState() {
    super.initState();
    _loadItineraryMarkers();
  }

  List<Place> get _places => _service.placesFor(widget.trip.id);

  List<Place> get _filteredPlaces {
    if (_searchQuery.isEmpty) return _places;

    return _places.where((place) {
      return place.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          place.address.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  void _showSnackBar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _addPlace() async {
    final formKey = GlobalKey<FormState>();
    String name = '';
    String address = '';

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Add a Place'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Place name',
                  hintText: 'e.g. Eiffel Tower',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
                textCapitalization: TextCapitalization.words,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter a place name'
                    : null,
                onSaved: (value) => name = value!.trim(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Address or location',
                  hintText: 'e.g. Paris, France',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter a location'
                    : null,
                onSaved: (value) => address = value!.trim(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                formKey.currentState!.save();
                Navigator.pop(dialogContext, {
                  'name': name,
                  'address': address,
                });
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _pink,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save Place'),
          ),
        ],
      ),
    );

    if (!mounted || result == null) return;

    setState(() => _saving = true);

    final nextId =
        _service.places.fold<int>(
          0,
          (maxId, place) => place.id > maxId ? place.id : maxId,
        ) +
        1;

    try {
      //need geocoding. as class to access functions
      final locations = await geocoding.locationFromAddress(result['address']!);

      if (locations.isEmpty) {
        _showSnackBar('Could not find coordinates for this address.');
        return;
      }

      final place = Place(
        id: nextId,
        tripId: widget.trip.id,
        name: result['name']!,
        address: result['address']!,
        latitude: locations.first.latitude,
        longitude: locations.first.longitude,
      );

      _service.places.add(place);

      try {
        await _service.saveAllData();
      } catch (error) {
        _service.places.remove(place);
        _showSnackBar('Could not save this place.');
        return;
      }

      if (!mounted) return;

      setState(() => _searchQuery = '');
      _showSnackBar('Place added to your trip!');
    } catch (error) {
      _showSnackBar('Could not find this location. Check the address.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deletePlace(Place place) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Remove this place?'),
        content: Text('Remove "${place.name}" from your saved places?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _pink,
              foregroundColor: Colors.white,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    setState(() => _saving = true);
    final index = _service.places.indexOf(place);

    try {
      _service.places.remove(place);
      await _service.saveAllData();

      if (!mounted) return;
      _showSnackBar('Place removed successfully.');
    } catch (error) {
      if (index >= 0 && !_service.places.contains(place)) {
        _service.places.insert(index, place);
      }
      _showSnackBar('Could not remove this place.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  IconData _iconForPlace(String name) {
    final value = name.toLowerCase();

    if (value.contains('hotel') || value.contains('inn')) {
      return Icons.hotel_outlined;
    }
    if (value.contains('restaurant') || value.contains('cafe')) {
      return Icons.restaurant_outlined;
    }
    if (value.contains('park')) {
      return Icons.park_outlined;
    }
    if (value.contains('airport')) {
      return Icons.flight_outlined;
    }

    return Icons.location_on_outlined;
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _borderColor),
      ),
      child: TextField(
        onChanged: (value) {
          setState(() => _searchQuery = value);
        },
        decoration: const InputDecoration(
          hintText: 'Search for places...',
          prefixIcon: Icon(Icons.search, size: 20),
          border: InputBorder.none,
          hintStyle: TextStyle(fontSize: 15),
        ),
      ),
    );
  }

  Widget _buildDirectionsSection() {
    final validPlaces = _places
        .where((place) => place.latitude != 0.0 || place.longitude != 0.0)
        .toList();

    return Card(
      color: _cardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: _borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Get Directions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<Place>(
              initialValue: _startPlace,
              decoration: const InputDecoration(
                labelText: 'Starting location',
                border: OutlineInputBorder(),
              ),
              items: validPlaces.map((place) {
                return DropdownMenuItem<Place>(
                  value: place,
                  child: Text(place.name),
                );
              }).toList(),
              onChanged: (place) {
                setState(() {
                  _startPlace = place;
                  _routeResult = null;
                });
              },
            ),

            const SizedBox(height: 12),

            DropdownButtonFormField<Place>(
              initialValue: _destinationPlace,
              decoration: const InputDecoration(
                labelText: 'Destination',
                border: OutlineInputBorder(),
              ),
              items: validPlaces.map((place) {
                return DropdownMenuItem<Place>(
                  value: place,
                  child: Text(place.name),
                );
              }).toList(),
              onChanged: (place) {
                setState(() {
                  _destinationPlace = place;
                  _routeResult = null;
                });
              },
            ),

            const SizedBox(height: 14),

            FilledButton.icon(
              onPressed: _calculatingRoute || validPlaces.length < 2
                  ? null
                  : _calculateRoute,
              icon: const Icon(Icons.directions),
              label: Text(
                _calculatingRoute ? 'Calculating...' : 'Get Directions',
              ),
            ),
            if (_routeResult != null) ...[
              const SizedBox(height: 12),
              Text(
                'Distance: '
                '${(_routeResult!.distanceMeters / 1000).toStringAsFixed(2)} km',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'Estimated travel time: '
                '${_routeResult!.duration.inMinutes} minutes',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],

            if (validPlaces.length < 2)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Add at least two places with valid coordinates to get directions.',
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _calculateRoute() async {
    if (_startPlace == null || _destinationPlace == null) {
      _showSnackBar('Please select both locations.');
      return;
    }

    if (_startPlace!.id == _destinationPlace!.id) {
      _showSnackBar('Please select two different places.');
      return;
    }

    setState(() {
      _calculatingRoute = true;
      _routeResult = null;
    });

    try {
      final result = await _directionsService.getRoute(
        origin: LatLng(_startPlace!.latitude, _startPlace!.longitude),
        destination: LatLng(
          _destinationPlace!.latitude,
          _destinationPlace!.longitude,
        ),
      );

      if (!mounted) return;

      setState(() {
        _routeResult = result;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fitMapToRoute();
      });

      _showSnackBar('Route calculated successfully!');
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('Could not calculate route: $error');
    } finally {
      if (mounted) {
        setState(() {
          _calculatingRoute = false;
        });
      }
    }
  }

  Future<void> _loadItineraryMarkers() async {
    final activities = _service.itineraryFor(widget.trip.id);

    for (final activity in activities) {
      if (activity.location.trim().isEmpty) {
        continue;
      }

      try {
        final locations = await geocoding.locationFromAddress(
          activity.location,
        );

        if (locations.isNotEmpty) {
          _itineraryCoordinates[activity.id] = LatLng(
            locations.first.latitude,
            locations.first.longitude,
          );
        }
      } catch (error) {
        debugPrint('Could not find location for ${activity.title}: $error');
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _fitMapToRoute() {
    if (_mapController == null || _routeResult == null) return;

    final points = _routeResult!.points;

    if (points.isEmpty) return;

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 35));
  }

  Widget _buildMapPreview() {
    //create markers for saved places
    final Set<Marker> markers = _places
        .where((place) => place.latitude != 0.0 || place.longitude != 0.0)
        .map((place) {
          return Marker(
            markerId: MarkerId(place.id.toString()),
            position: LatLng(place.latitude, place.longitude),
            infoWindow: InfoWindow(title: place.name, snippet: place.address),
          );
        })
        .toSet();

    //add itinerary activity markers in blue
    for (final activity in _service.itineraryFor(widget.trip.id)) {
      final coordinates = _itineraryCoordinates[activity.id];

      if (coordinates != null) {
        markers.add(
          Marker(
            markerId: MarkerId('itinerary_${activity.id}'),
            position: coordinates,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueAzure,
            ),
            infoWindow: InfoWindow(
              title: activity.title,
              snippet: activity.location,
            ),
          ),
        );
      }
    }

    //draw calculated route
    final Set<Polyline> polylines = {};

    if (_routeResult != null) {
      polylines.add(
        Polyline(
          polylineId: const PolylineId('route'),
          points: _routeResult!.points,
          color: _pink,
          width: 5,
        ),
      );
    }
    final validPlaces = _places
        .where((place) => place.latitude != 0.0 || place.longitude != 0.0)
        .toList();

    final initialPosition = validPlaces.isNotEmpty
        ? LatLng(validPlaces.first.latitude, validPlaces.first.longitude)
        : const LatLng(45.5019, -73.5674);

    return Container(
      height: 180,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
      child: GoogleMap(
        onMapCreated: (controller) {
          _mapController = controller;

          if (_routeResult != null) {
            _fitMapToRoute();
          }
        },
        initialCameraPosition: CameraPosition(
          target: initialPosition,
          zoom: 12,
        ),
        markers: markers,
        polylines: polylines, //will displays lines of route
        mapType: MapType.normal,
        zoomControlsEnabled: true,
        myLocationButtonEnabled: false,
      ),
    );
  }

  Widget _buildPlaceCard(Place place) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: _cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: _borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _iconBoxColor,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                _iconForPlace(place.name),
                color: _iconColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.near_me_outlined, size: 12, color: _mutedText),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          place.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, color: _mutedText),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Delete place',
              onPressed: _saving ? null : () => _deletePlace(place),
              icon: const Icon(Icons.more_vert, size: 21),
              color: _mutedText,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final places = _filteredPlaces;

    return Scaffold(
      endDrawer: AppDrawer(
        trip: widget.trip,
        onReturn: () {
          if (mounted) setState(() {});
        },
      ),
      backgroundColor: _background,
      appBar: AppBar(title: const Text('Places & Map')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  _buildSearchBar(),
                  const SizedBox(height: 12),
                  _buildMapPreview(),
                  const SizedBox(height: 12),

                  // Open the parking location and directions screen.
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                ParkingScreen(trip: widget.trip),
                          ),
                        );
                      },
                      icon: const Icon(Icons.local_parking),
                      label: const Text('Find My Parked Car'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context)
                            .colorScheme
                            .onPrimary,
                      ),
                    ),
                  ),

                  _buildDirectionsSection(),
                  const SizedBox(height: 20),
                  const Text(
                    'Saved Places',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  if (places.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: _cardColor,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.bookmark_border, size: 38, color: _pink),
                          const SizedBox(height: 10),
                          Text(
                            _searchQuery.isEmpty
                                ? 'No saved places yet.'
                                : 'No places found.',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Add a place to keep track of your destinations.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 15, color: _mutedText),
                          ),
                        ],
                      ),
                    )
                  else
                    ...places.map(_buildPlaceCard),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: _background,
                border: Border(top: BorderSide(color: _borderColor)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _addPlace,
                  icon: const Icon(Icons.add, size: 19),
                  label: Text(_saving ? 'Saving...' : 'Add Place'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}