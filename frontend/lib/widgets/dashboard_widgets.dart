import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../models/health_model.dart';
import '../models/device_model.dart';
import '../services/activity_provider.dart';
import '../services/emergency_provider.dart';
import '../models/emergency_event_model.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:async';

class GreetingCard extends StatelessWidget {
  final String caregiverName;
  final String patientName;

  const GreetingCard({
    super.key,
    required this.caregiverName,
    required this.patientName,
  });

  String getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${getGreeting()}, $caregiverName',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.monitor_heart,
                  size: 18,
                  color: Theme.of(context).colorScheme.secondary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Monitoring: $patientName',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimaryContainer.withOpacity(0.8),
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class VitalSignsCard extends StatelessWidget {
  final HealthData healthData;

  const VitalSignsCard({super.key, required this.healthData});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Vital Signs',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildVitalItem(
                  context,
                  Icons.favorite,
                  '${healthData.heartRate.round()}',
                  'BPM',
                  Colors.redAccent,
                ),
                _buildVitalItem(
                  context,
                  Icons.thermostat,
                  '${healthData.temperature.toStringAsFixed(1)}',
                  '°C',
                  Colors.orangeAccent,
                ),
                _buildVitalItem(
                  context,
                  Icons.opacity,
                  '${healthData.oxygenLevel.round()}',
                  '%',
                  Colors.blueAccent,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVitalItem(BuildContext context, IconData icon, String value, String unit, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(
          unit,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
        ),
      ],
    );
  }
}

class WatchStatusCard extends StatelessWidget {
  final PatientDeviceInfo deviceInfo;

  const WatchStatusCard({super.key, required this.deviceInfo});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (deviceInfo.isConnected ? Colors.green : Colors.grey).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                deviceInfo.isConnected ? Icons.watch : Icons.watch_off,
                color: deviceInfo.isConnected ? Colors.green : Colors.grey,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    deviceInfo.isConnected ? 'Connected' : 'Disconnected',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: deviceInfo.isConnected ? Colors.green : Colors.grey,
                        ),
                  ),
                  Text(
                    'Last sync: ${deviceInfo.lastSync.hour}:${deviceInfo.lastSync.minute.toString().padLeft(2, '0')}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Icon(
                  _getBatteryIcon(deviceInfo.batteryLevel),
                  color: _getBatteryColor(deviceInfo.batteryLevel),
                ),
                Text(
                  '${deviceInfo.batteryLevel}%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _getBatteryColor(deviceInfo.batteryLevel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _getBatteryIcon(int level) {
    if (level > 80) return Icons.battery_full;
    if (level > 50) return Icons.battery_6_bar;
    if (level > 20) return Icons.battery_3_bar;
    return Icons.battery_alert;
  }

  Color _getBatteryColor(int level) {
    if (level > 20) return Colors.green;
    return Colors.red;
  }
}

class LiveLocationCard extends StatefulWidget {
  final HealthData healthData;

  const LiveLocationCard({super.key, required this.healthData});

  @override
  State<LiveLocationCard> createState() => _LiveLocationCardState();
}

class _LiveLocationCardState extends State<LiveLocationCard> {
  GoogleMapController? _mapController;
  String _currentAddress = 'Fetching address...';

  @override
  void initState() {
    super.initState();
    _updateAddress();
  }

  @override
  void didUpdateWidget(LiveLocationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.healthData.latitude != oldWidget.healthData.latitude ||
        widget.healthData.longitude != oldWidget.healthData.longitude) {
      _updateAddress();
      _animateCamera();
    }
  }

  Future<void> _updateAddress() async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        widget.healthData.latitude, 
        widget.healthData.longitude
      );
      if (placemarks.isNotEmpty && mounted) {
        Placemark place = placemarks[0];
        setState(() {
          _currentAddress = '${place.street}, ${place.locality}';
        });
      }
    } catch (e) {
      debugPrint('Reverse geocoding error on dashboard: $e');
      if (mounted) {
        setState(() {
          _currentAddress = 'Address unavailable';
        });
      }
    }
  }

  void _animateCamera() {
    _mapController?.animateCamera(
      CameraUpdate.newLatLng(
        LatLng(widget.healthData.latitude, widget.healthData.longitude),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shadowColor: Colors.black12,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        children: [
          SizedBox(
            height: 200,
            width: double.infinity,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(widget.healthData.latitude, widget.healthData.longitude),
                zoom: 15,
              ),
              onMapCreated: (controller) => _mapController = controller,
              markers: {
                Marker(
                  markerId: const MarkerId('patient'),
                  position: LatLng(widget.healthData.latitude, widget.healthData.longitude),
                  infoWindow: InfoWindow(title: _currentAddress),
                ),
              },
              zoomControlsEnabled: false,
              myLocationButtonEnabled: false,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const Icon(Icons.location_on, color: Colors.blueAccent),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentAddress,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Zone: ${widget.healthData.geofenceZone}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                _buildGeofenceIndicator(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeofenceIndicator(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: widget.healthData.isInsideGeofence ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: widget.healthData.isInsideGeofence ? Colors.green : Colors.red,
        ),
      ),
      child: Text(
        widget.healthData.isInsideGeofence ? 'INSIDE' : 'OUTSIDE',
        style: TextStyle(
          color: widget.healthData.isInsideGeofence ? Colors.green : Colors.red,
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }
}

class FallAlertBanner extends StatelessWidget {
  final bool show;

  const FallAlertBanner({super.key, required this.show});

  @override
  Widget build(BuildContext context) {
    if (!show) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.warning, color: Colors.white, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FALL DETECTED',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Text(
                  'Patient may need assistance immediately!',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.red,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('HELP'),
          ),
        ],
      ),
    );
  }
}

class DailyGoalsSection extends StatefulWidget {
  const DailyGoalsSection({super.key});

  @override
  State<DailyGoalsSection> createState() => _DailyGoalsSectionState();
}

class _DailyGoalsSectionState extends State<DailyGoalsSection> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ActivityProvider>(
      builder: (context, activityProvider, child) {
        final summary = activityProvider.activityHistory?.summary;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daily Progress',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildGoalProgress('Steps', activityProvider.stepProgress, Colors.orange),
                _buildGoalProgress('Water', activityProvider.waterProgress, Colors.blue),
                _buildGoalProgress('Sleep', activityProvider.sleepProgress, Colors.indigo),
                _buildGoalProgress('Exercise', activityProvider.exerciseProgress, Colors.green),
              ],
            ),
            const SizedBox(height: 24),
            TabBar(
              controller: _tabController,
              labelColor: Theme.of(context).colorScheme.primary,
              unselectedLabelColor: Colors.grey,
              indicatorColor: Theme.of(context).colorScheme.primary,
              tabs: const [
                Tab(text: 'Exercise'),
                Tab(text: 'Water'),
                Tab(text: 'Sleep'),
              ],
            ),
            SizedBox(
              height: 280,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildExerciseTab(activityProvider),
                  _buildWaterTab(activityProvider),
                  _buildSleepTab(activityProvider),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGoalProgress(String label, double progress, Color color) {
    return Column(
      children: [
        CircularPercentIndicator(
          radius: 35.0,
          lineWidth: 6.0,
          percent: progress,
          center: Text("${(progress * 100).toInt()}%", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
          progressColor: color,
          backgroundColor: color.withOpacity(0.1),
          circularStrokeCap: CircularStrokeCap.round,
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildExerciseTab(ActivityProvider provider) {
    final exercises = provider.activityHistory?.exercises ?? [];
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        if (exercises.isEmpty)
          const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('No workouts recorded today', style: TextStyle(color: Colors.grey))))
        else
          ...exercises.take(3).map((ex) => _buildActivityTile(
            ex.name, 
            '${ex.duration} mins', 
            '${ex.calories} kcal', 
            ex.intensity, 
            Icons.directions_walk
          )),
        const SizedBox(height: 16),
        Center(
          child: ElevatedButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/activity'),
            icon: const Icon(Icons.add),
            label: const Text('Manage Activity'),
          ),
        ),
      ],
    );
  }

  Widget _buildWaterTab(ActivityProvider provider) {
    final total = provider.activityHistory?.summary.totalWater ?? 0;
    return Column(
      children: [
        const SizedBox(height: 16),
        ListTile(
          leading: const Icon(Icons.local_drink, color: Colors.blue),
          title: Text('Total Intake: ${total}ml'),
          subtitle: const Text('Goal: 2000ml'),
        ),
        const Spacer(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildQuickAddButton(provider, 'Glass', 250, Icons.water_drop, Colors.blue),
            _buildQuickAddButton(provider, 'Small Bottle', 500, Icons.wine_bar, Colors.cyan),
            _buildQuickAddButton(provider, 'Tea/Coffee', 150, Icons.emoji_food_beverage, Colors.brown),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildSleepTab(ActivityProvider provider) {
    final summary = provider.activityHistory?.summary;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        ListTile(
          leading: const Icon(Icons.bedtime, color: Colors.indigo),
          title: Text('${summary?.lastSleepDuration ?? '0h 0m'} Sleep'),
          subtitle: const Text('Last recorded quality: Good'),
        ),
        const SizedBox(height: 8),
        Center(
          child: ElevatedButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/activity'),
            icon: const Icon(Icons.open_in_new),
            label: const Text('View Sleep History'),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityTile(String title, String duration, String kcal, String intensity, IconData icon) {
    return ListTile(
      leading: CircleAvatar(child: Icon(icon, size: 20)),
      title: Text(title),
      subtitle: Text('$duration • $kcal • $intensity'),
      trailing: const Icon(Icons.chevron_right),
    );
  }

  Widget _buildQuickAddButton(ActivityProvider provider, String label, int ml, IconData icon, Color color) {
    return Column(
      children: [
        IconButton.filled(
          onPressed: () async {
            final success = await provider.addWater(label, ml);
            if (success && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Added $ml ml of $label'), duration: const Duration(seconds: 1)),
              );
            }
          },
          icon: Icon(icon),
          style: IconButton.styleFrom(backgroundColor: color.withOpacity(0.1), foregroundColor: color),
        ),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class EmergencyAlertBanner extends StatefulWidget {
  const EmergencyAlertBanner({super.key});

  @override
  State<EmergencyAlertBanner> createState() => _EmergencyAlertBannerState();
}

class _EmergencyAlertBannerState extends State<EmergencyAlertBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<EmergencyProvider>(
      builder: (context, provider, child) {
        if (provider.activeEvents.isEmpty) {
          return const SizedBox.shrink();
        }

        final event = provider.activeEvents.first;
        debugPrint('📺 RENDERING EmergencyAlertBanner: ID=${event.id}, Status=${event.status}, Remaining=${event.remainingSeconds}');
        
        final seconds = event.remainingSeconds;
        final isEscalated = event.isEscalated;

        // Auto-Trigger Escalation Logic
        if (isEscalated) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            provider.autoEscalate(event);
          });
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isEscalated ? Colors.red.shade900 : Colors.red,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.red.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                   Icon(
                    isEscalated ? Icons.phone_in_talk : Icons.timer_outlined, 
                    color: Colors.white, 
                    size: 32
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEscalated ? 'ALERT ESCALATED' : 'EMERGENCY ALERT',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          isEscalated 
                            ? 'Contacting emergency services...' 
                            : 'Auto-call in $seconds seconds',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        final success = await provider.cancelAlert();
                        if (success && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Alert Acknowledged. Status reset to safe.'))
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.red,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('ACKNOWLEDGE', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
