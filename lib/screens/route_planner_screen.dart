import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class RoutePlannerScreen extends StatefulWidget {
  const RoutePlannerScreen({super.key});

  @override
  State<RoutePlannerScreen> createState() => _RoutePlannerScreenState();
}

class _RoutePlannerScreenState extends State<RoutePlannerScreen> {
  final TextEditingController _sourceController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  final TextEditingController _backendController =
      TextEditingController(text: 'http://127.0.0.1:5000/get-route');

  bool _loading = false;
  String? _error;
  List<dynamic> _route = [];
  double? _pathCost;

  List<LatLng> get _routePoints {
    final points = <LatLng>[];
    for (final item in _route) {
      if (item is Map<String, dynamic>) {
        final lat = item['lat'];
        final lng = item['lng'];
        if (lat is num && lng is num) {
          points.add(LatLng(lat.toDouble(), lng.toDouble()));
        }
      }
    }
    return points;
  }

  LatLngBounds? get _routeBounds {
    final pts = _routePoints;
    if (pts.isEmpty) return null;

    double minLat = pts.first.latitude;
    double maxLat = pts.first.latitude;
    double minLng = pts.first.longitude;
    double maxLng = pts.first.longitude;
    for (final p in pts) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    return LatLngBounds(
      LatLng(minLat, minLng),
      LatLng(maxLat, maxLng),
    );
  }

  @override
  void dispose() {
    _sourceController.dispose();
    _destinationController.dispose();
    _backendController.dispose();
    super.dispose();
  }

  Future<void> _fetchSafestRoute() async {
    final backendUrl = _backendController.text.trim();
    final source = _sourceController.text.trim();
    final destination = _destinationController.text.trim();

    if (source.isEmpty || destination.isEmpty) {
      setState(() {
        _error = 'Please enter both source and destination.';
        _route = [];
        _pathCost = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _route = [];
      _pathCost = null;
    });

    try {
      final uri = Uri.parse(backendUrl);
      final payload = jsonEncode(<String, dynamic>{
        'source': source,
        'destination': destination,
      });

      final res = await http.post(
        uri,
        headers: const {'Content-Type': 'application/json'},
        body: payload,
      );

      final body = jsonDecode(res.body);
      if (res.statusCode != 200) {
        setState(() {
          _error = (body['error'] ?? 'Request failed').toString();
        });
        return;
      }

      setState(() {
        _route = (body['route'] as List?) ?? [];
        final cost = body['path_cost'];
        _pathCost = cost == null ? null : (cost as num).toDouble();
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to call backend: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final routePoints = _routePoints;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF800000),
        centerTitle: true,
        title: const Text(
          'Safest Route (Source -> Destination)',
          style: TextStyle(fontSize: 14),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter Source and Destination',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _backendController,
                decoration: const InputDecoration(
                  labelText: 'Backend URL',
                  hintText: 'http://127.0.0.1:5000/get-route',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _sourceController,
                decoration: const InputDecoration(
                  labelText: 'Source',
                  hintText: 'lat,lng  e.g. 9.98,78.02  OR road_name',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _destinationController,
                decoration: const InputDecoration(
                  labelText: 'Destination',
                  hintText: 'lat,lng  e.g. 9.99,78.03  OR road_name',
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF800000),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _loading ? null : _fetchSafestRoute,
                  child: _loading
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Find Safest Route',
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                ),
              ],
              if (_pathCost != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Path cost (lower is safer): ${_pathCost!.toStringAsFixed(4)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],

              const SizedBox(height: 12),
              if (routePoints.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 320,
                    width: double.infinity,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: routePoints.first,
                        initialZoom: 13,
                        initialCameraFit: _routeBounds == null
                            ? null
                            : CameraFit.bounds(bounds: _routeBounds!),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'kavalan_clone',
                        ),
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: routePoints,
                              strokeWidth: 5,
                              color: const Color(0xFF800000),
                            ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: routePoints.first,
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.my_location,
                                color: Color(0xFF800000),
                                size: 28,
                              ),
                            ),
                            if (routePoints.length > 1)
                              Marker(
                                point: routePoints.last,
                                width: 40,
                                height: 40,
                                child: const Icon(
                                  Icons.flag,
                                  color: Color(0xFF800000),
                                  size: 28,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              else
                Container(
                  height: 320,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'Route map will appear here after you press Find Safest Route.',
                    textAlign: TextAlign.center,
                  ),
                ),

              if (_route.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Safest path points: ${_route.length}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ListView.builder(
                  itemCount: _route.length < 200 ? _route.length : 200,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    final p = _route[index] as Map<String, dynamic>;
                    final roadName = p['road_name']?.toString() ?? '';
                    final lat = p['lat'];
                    final lng = p['lng'];

                    return ListTile(
                      dense: true,
                      title: Text(
                        roadName.isEmpty ? 'Route Point $index' : roadName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        'lat: $lat, lng: $lng',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

