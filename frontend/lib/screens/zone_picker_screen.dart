import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/geofence_model.dart';
import '../models/health_model.dart';

class ZonePickerScreen extends StatefulWidget {
  final HealthData? initialLocation;
  final GeofenceZone? existingZone;

  const ZonePickerScreen({
    super.key,
    this.initialLocation,
    this.existingZone,
  });

  @override
  State<ZonePickerScreen> createState() => _ZonePickerScreenState();
}

class _ZonePickerScreenState extends State<ZonePickerScreen> {
  late LatLng _center;
  double _radius = 100.0;
  final TextEditingController _nameController = TextEditingController();
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    const double defaultLat = 11.259486;
    const double defaultLng = 75.874951;

    if (widget.existingZone != null) {
      _center = LatLng(widget.existingZone!.latitude, widget.existingZone!.longitude);
      _radius = widget.existingZone!.radius;
      _nameController.text = widget.existingZone!.zoneName;
    } else if (widget.initialLocation != null && 
               widget.initialLocation!.latitude != 0.0 && 
               widget.initialLocation!.longitude != 0.0) {
      _center = LatLng(widget.initialLocation!.latitude, widget.initialLocation!.longitude);
      _radius = 150.0;
      _nameController.text = 'New Safe Zone';
    } else {
      _center = const LatLng(defaultLat, defaultLng);
      _radius = 150.0;
      _nameController.text = 'New Safe Zone';
    }
  }

  void _onTap(LatLng position) {
    setState(() {
      _center = position;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingZone == null ? 'Create Safe Zone' : 'Edit Safe Zone'),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _center,
              zoom: 16,
            ),
            onMapCreated: (controller) => _mapController = controller,
            onTap: _onTap,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            markers: {
              Marker(
                markerId: const MarkerId('center'),
                position: _center,
                draggable: true,
                onDragEnd: _onTap,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
              ),
            },
            circles: {
              Circle(
                circleId: const CircleId('geofence'),
                center: _center,
                radius: _radius,
                fillColor: Colors.blue.withOpacity(0.15),
                strokeColor: Colors.blue.withOpacity(0.5),
                strokeWidth: 2,
              ),
            },
          ),
          
          // UI Overlay
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                   // Map control buttons could go here
                ],
              ),
            ),
          ),

          // Bottom Configuration Panel
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'Zone Name (e.g. Home)',
                      prefixIcon: const Icon(Icons.edit_location_alt_outlined, color: Colors.blue),
                      filled: true,
                      fillColor: Colors.grey.withOpacity(0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Safe Radius',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${_radius.toInt()}m',
                          style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: _radius,
                    min: 50,
                    max: 2000,
                    onChanged: (value) {
                      setState(() {
                        _radius = value;
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_nameController.text.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Please enter a zone name')),
                          );
                          return;
                        }
                        Navigator.pop(context, {
                          'zone_name': _nameController.text,
                          'latitude': _center.latitude,
                          'longitude': _center.longitude,
                          'radius': _radius,
                          'active': true,
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text(
                        'Confirm & Save Zone',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
