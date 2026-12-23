import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../services/api_client.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  Set<Polyline> _historyPolylines = {};

  String? _selectedDriver;
  DateTime _selectedDate = DateTime.now();
  List<String> _availableDrivers = [];
  bool _isLoadingHistory = false;

  Position? _adminLocation;
  double? _distanceKm;

  io.Socket? _socket;
  final Map<String, LatLng> _driverLocations = {};

  @override
  void initState() {
    super.initState();
    _fetchAvailableDrivers();
    _initAdminLocation();
    _initSocket();
  }

  @override
  void dispose() {
    _socket?.disconnect();
    _socket?.dispose();
    super.dispose();
  }

  void _initSocket() async {
    // 1. Initial REST API load of current driver positions
    try {
      final data = await ApiClient.instance.getJson('/api/driver/locations');
      if (data is List && mounted) {
        setState(() {
          for (final item in data) {
            final driverName = (item['driverName'] ?? item['id'] ?? '').toString();
            final lat = _toDouble(item['latitude']);
            final lng = _toDouble(item['longitude']);
            if (driverName.isNotEmpty && lat != null && lng != null) {
              _driverLocations[driverName] = LatLng(lat, lng);
            }
          }
        });
      }
    } catch (e) {
      debugPrint("Error fetching initial driver locations: $e");
    }

    // 2. Setup Socket.io client connection
    try {
      final authHeaders = await ApiClient.instance.authorizationHeaders();
      if (!mounted) return;
      _socket = io.io(
        ApiClient.baseUrl,
        io.OptionBuilder()
            .setTransports(['websocket'])
            .enableForceNew()
            .setExtraHeaders(authHeaders)
            .disableAutoConnect()
            .build(),
      );

      _socket?.onConnect((_) {
        debugPrint('Connected to WebSocket server');
      });

      _socket?.on('location_update', (data) {
        if (data is Map) {
          final driverName = (data['driverName'] ?? '').toString();
          final lat = _toDouble(data['latitude']);
          final lng = _toDouble(data['longitude']);
          if (driverName.isNotEmpty && lat != null && lng != null) {
            if (mounted) {
              setState(() {
                _driverLocations[driverName] = LatLng(lat, lng);
              });
            }
          }
        }
      });

      _socket?.onDisconnect((reason) {
        if (mounted && reason == 'io server disconnect') {
          _socket?.dispose();
          _initSocket();
        }
      });
      _socket?.connect();
    } catch (e) {
      debugPrint("Socket init error: $e");
    }
  }

  Future<void> _initAdminLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    if (!mounted) return;
    setState(() => _adminLocation = position);
  }

  Future<void> _fetchAvailableDrivers() async {
    final names = <String>{};

    final driversSnap = await FirebaseFirestore.instance
        .collection('drivers')
        .get();
    for (final doc in driversSnap.docs) {
      final data = doc.data();
      final name = (data['name'] ?? data['driverName'] ?? doc.id)
          .toString()
          .trim();
      if (name.isNotEmpty) names.add(name);
    }

    final locationsSnap = await FirebaseFirestore.instance
        .collection('driver_locations')
        .get();
    for (final doc in locationsSnap.docs) {
      final data = doc.data();
      final name = (data['driverName'] ?? doc.id).toString().trim();
      if (name.isNotEmpty) names.add(name);
    }

    if (!mounted) return;
    setState(() => _availableDrivers = names.toList()..sort());
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      if (_selectedDriver != null) await _fetchDriverHistory();
    }
  }

  Future<void> _fetchDriverHistory() async {
    if (_selectedDriver == null) return;

    setState(() => _isLoadingHistory = true);

    try {
      final data = await ApiClient.instance.getJson(
        '/api/driver/location-history/${Uri.encodeComponent(_selectedDriver!)}',
        query: {'date': _selectedDate.toIso8601String().split('T').first},
      );
      final points = <LatLng>[];
      for (final item in data as List) {
        final lat = _toDouble(item['lat']);
        final lng = _toDouble(item['lng']);
        if (lat != null && lng != null) points.add(LatLng(lat, lng));
      }

      if (!mounted) return;
      setState(() {
        _historyPolylines = points.isEmpty
            ? {}
            : {
                Polyline(
                  polylineId: const PolylineId('history_route'),
                  points: points,
                  color: Colors.blueAccent.withValues(alpha: 0.55),
                  width: 5,
                ),
              };
      });

      if (points.isNotEmpty) {
        _zoomToBounds(points);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No route history found in the last 24 hours.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading history: $e')));
    } finally {
      if (mounted) setState(() => _isLoadingHistory = false);
    }
  }

  double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  void _zoomToBounds(List<LatLng> points) {
    if (points.isEmpty || _mapController == null) return;

    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;

    for (final point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    if (minLat == maxLat && minLng == maxLng) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(points.first, 14),
      );
      return;
    }

    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        70,
      ),
    );
  }

  void _clearRoute() {
    setState(() {
      _selectedDriver = null;
      _distanceKm = null;
      _historyPolylines = {};
    });
  }

  void _updateDistanceIfChanged(double? distanceKm) {
    if (distanceKm == null) return;
    if (_distanceKm != null && (_distanceKm! - distanceKm).abs() < 0.01) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _distanceKm = distanceKm);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Builder(
            builder: (context) {
              final markers = <Marker>{};
              final polylines = <Polyline>{..._historyPolylines};
              LatLng? selectedDriverPoint;

              if (_adminLocation != null) {
                markers.add(
                  Marker(
                    markerId: const MarkerId('ADMIN'),
                    position: LatLng(
                      _adminLocation!.latitude,
                      _adminLocation!.longitude,
                    ),
                    infoWindow: const InfoWindow(title: 'You (Admin)'),
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueBlue,
                    ),
                  ),
                );
              }

              _driverLocations.forEach((driverName, point) {
                markers.add(
                  Marker(
                    markerId: MarkerId(driverName),
                    position: point,
                    infoWindow: InfoWindow(title: driverName),
                    icon: BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueGreen,
                    ),
                  ),
                );

                if (driverName == _selectedDriver) {
                  selectedDriverPoint = point;
                }
              });

              if (_adminLocation != null && selectedDriverPoint != null) {
                final adminPoint = LatLng(
                  _adminLocation!.latitude,
                  _adminLocation!.longitude,
                );
                final distanceMeters = Geolocator.distanceBetween(
                  adminPoint.latitude,
                  adminPoint.longitude,
                  selectedDriverPoint!.latitude,
                  selectedDriverPoint!.longitude,
                );
                final distanceKm = distanceMeters / 1000;
                _updateDistanceIfChanged(distanceKm);

                polylines.add(
                  Polyline(
                    polylineId: const PolylineId('admin_driver_distance'),
                    points: [adminPoint, selectedDriverPoint!],
                    color: Colors.redAccent.withValues(alpha: 0.45),
                    width: 4,
                    patterns: [PatternItem.dash(24), PatternItem.gap(14)],
                  ),
                );
              }

              return GoogleMap(
                initialCameraPosition: const CameraPosition(
                  target: LatLng(20.5937, 78.9629),
                  zoom: 5,
                ),
                onMapCreated: (controller) => _mapController = controller,
                markers: markers,
                polylines: polylines,
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
              );
            },
          ),
          Positioned(
            top: 40,
            left: 16,
            right: 16,
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Track Driver',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            decoration: const InputDecoration(
                              isDense: true,
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            hint: const Text('Select Driver'),
                            initialValue: _selectedDriver,
                            items: _availableDrivers
                                .map(
                                  (driver) => DropdownMenuItem(
                                    value: driver,
                                    child: Text(driver),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) async {
                              setState(() {
                                _selectedDriver = value;
                                _distanceKm = null;
                              });
                              await _fetchDriverHistory();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(
                            '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                          ),
                        ),
                      ],
                    ),
                    if (_adminLocation == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text(
                          'Enable location permission to show admin distance.',
                          style: TextStyle(color: Colors.orange, fontSize: 12),
                        ),
                      ),
                    if (_distanceKm != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.straighten,
                                color: Colors.blue,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'You are ${_distanceKm!.toStringAsFixed(2)} km away from the vehicle.',
                                  style: const TextStyle(
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_isLoadingHistory)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: LinearProgressIndicator(),
                      ),
                    if (_selectedDriver != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: _clearRoute,
                          icon: const Icon(Icons.clear, color: Colors.red),
                          label: const Text(
                            'Clear',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
