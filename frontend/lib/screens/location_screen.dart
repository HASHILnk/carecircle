import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/health_model.dart';

class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  GoogleMapController? _mapController;
  HealthData? _currentLocation;
  String _address = 'Fetching address...';
  bool _isLoading = true;
  bool _isTracking = true;
  Timer? _refreshTimer;
  final int _patientId = 1; // Default patient ID for demonstration
  
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _fetchLocation();
    _startRefreshTimer();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  void _startRefreshTimer() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_isTracking) {
        _fetchLocation(isRefresh: true);
      }
    });
  }

  Future<void> _fetchLocation({bool isRefresh = false}) async {
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final healthData = await apiService.getHealthData(_patientId);

      if (mounted) {
        setState(() {
          _currentLocation = healthData;
          _isLoading = false;
          if (healthData != null) {
            _updateMarkers(healthData.latitude, healthData.longitude);
            // Reverse Geocoding
            _getReverseGeocoding(healthData.latitude, healthData.longitude);
          }
        });

        // Update Camera
        if (_mapController != null && healthData != null) {
          _mapController!.animateCamera(
            CameraUpdate.newLatLng(
              LatLng(healthData.latitude, healthData.longitude),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error fetching location: $e');
      if (mounted && !isRefresh) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _getReverseGeocoding(double lat, double lng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty && mounted) {
        Placemark place = placemarks[0];
        setState(() {
          _address = '${place.street}, ${place.locality}, ${place.postalCode}, ${place.country}';
        });
      }
    } catch (e) {
      debugPrint('Reverse geocoding error: $e');
      if (mounted) {
        setState(() {
          _address = 'Address unavailable';
        });
      }
    }
  }

  void _updateMarkers(double lat, double lng) {
    _markers = {
      Marker(
        markerId: const MarkerId('patient_location'),
        position: LatLng(lat, lng),
        infoWindow: InfoWindow(title: 'Patient Location', snippet: _address),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      ),
    };
  }

  Future<void> _navigateToPatient() async {
    if (_currentLocation == null) return;
    final url = 'https://www.google.com/maps/search/?api=1&query=${_currentLocation!.latitude},${_currentLocation!.longitude}';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }

  void _shareLocation() {
    if (_currentLocation == null) return;
    final text = 'Patient is currently at: $_address\nCoordinates: ${_currentLocation!.latitude}, ${_currentLocation!.longitude}\nMaps Link: https://www.google.com/maps/search/?api=1&query=${_currentLocation!.latitude},${_currentLocation!.longitude}';
    Share.share(text);
  }

  Future<void> _callEmergency() async {
    const number = 'tel:108';
    if (await canLaunchUrl(Uri.parse(number))) {
      await launchUrl(Uri.parse(number));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Patient Location', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(_isTracking ? Icons.pause_circle_outline : Icons.play_circle_outline),
            onPressed: () {
              setState(() {
                _isTracking = !_isTracking;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(_isTracking ? 'Tracking resumed' : 'Tracking paused')),
              );
            },
            tooltip: _isTracking ? 'Pause Tracking' : 'Resume Tracking',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                _buildMap(),
                _buildDetailsOverlay(),
              ],
            ),
    );
  }

  Widget _buildMap() {
    if (_currentLocation == null) return const Center(child: Text('Location data unavailable'));

    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: LatLng(_currentLocation!.latitude, _currentLocation!.longitude),
        zoom: 16,
      ),
      onMapCreated: (controller) => _mapController = controller,
      markers: _markers,
      zoomControlsEnabled: false,
      myLocationButtonEnabled: false,
      mapToolbarEnabled: false,
    );
  }

  Widget _buildDetailsOverlay() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 120),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLocationInfoCard(),
            const SizedBox(height: 16),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationInfoCard() {
    return Card(
      elevation: 4,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.location_on, color: Colors.blue.shade700),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Current Location',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _isTracking ? Colors.green.shade50 : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _isTracking ? Colors.green : Colors.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _isTracking ? 'Active' : 'Paused',
                        style: TextStyle(
                          color: _isTracking ? Colors.green.shade700 : Colors.orange.shade700,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _address,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _buildCoordItem('Latitude', _currentLocation?.latitude.toStringAsFixed(6) ?? '---'),
                const SizedBox(width: 24),
                _buildCoordItem('Longitude', _currentLocation?.longitude.toStringAsFixed(6) ?? '---'),
              ],
            ),
            const Divider(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Last updated: ${DateFormat('HH:mm:ss').format(_currentLocation?.timestamp ?? DateTime.now())}',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                ),
                Icon(Icons.refresh, size: 16, color: Colors.grey.shade400),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoordItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 11)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: ElevatedButton.icon(
            onPressed: _navigateToPatient,
            icon: const Icon(Icons.navigation),
            label: const Text('Navigate'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        _buildCircularAction(Icons.share, _shareLocation, Colors.blue),
        const SizedBox(width: 12),
        _buildCircularAction(Icons.emergency, _callEmergency, Colors.red),
      ],
    );
  }

  Widget _buildCircularAction(IconData icon, VoidCallback onTap, Color color) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 56,
        width: 56,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Icon(icon, color: color),
      ),
    );
  }
}
