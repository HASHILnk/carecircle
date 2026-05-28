import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/notification_provider.dart';
import '../models/health_model.dart';
import '../models/device_model.dart';
import '../services/activity_provider.dart';
import '../services/emergency_provider.dart';
import '../widgets/dashboard_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  HealthData? _healthData;
  PatientDeviceInfo? _deviceInfo;
  bool _isLoading = true;
  String? _errorMessage;
  Timer? _refreshTimer;
  final int _patientId = 1; // Default patient ID for demonstration

  @override
  void initState() {
    super.initState();
    _fetchData();
    _startRefreshTimer();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _startRefreshTimer() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      _fetchData(isRefresh: true);
    });
  }

  Future<void> _fetchData({bool isRefresh = false}) async {
    if (!isRefresh) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      
      final activityProvider = Provider.of<ActivityProvider>(context, listen: false);
      
      final emergencyProvider = Provider.of<EmergencyProvider>(context, listen: false);
      
      final results = await Future.wait<dynamic>([
        apiService.getHealthData(_patientId),
        apiService.getDeviceInfo(_patientId),
        activityProvider.fetchActivityHistory(silent: isRefresh),
        emergencyProvider.fetchActiveEvents(),
      ]);

      if (mounted) {
        final newHealthData = results[0] as HealthData?;
        setState(() {
          _healthData = newHealthData;
          _deviceInfo = results[1] as PatientDeviceInfo?;
          _isLoading = false;
        });

        if (newHealthData != null) {
          _checkGeofenceAlert(newHealthData);
        }
      }
    } catch (e) {
      debugPrint('Error fetching dashboard data: $e');
      if (mounted && !isRefresh) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load data. Please check your connection.';
        });
      }
    }
  }

  bool _alertShown = false;
  void _checkGeofenceAlert(HealthData data) {
    if (!data.isInsideGeofence && !_alertShown) {
      _alertShown = true;
      _showGeofenceDialog(data);
    } else if (data.isInsideGeofence) {
      _alertShown = false;
    }
  }

  void _showGeofenceDialog(HealthData data) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning, color: Colors.red),
            const SizedBox(width: 8),
            const Text('GEOFENCE ALERT'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('The patient has left the safe zone: ${data.geofenceZone}'),
            const SizedBox(height: 12),
            Text('Current status: OUTSIDE', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('DISMISS'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, '/location');
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('TRACK NOW'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('CareCircle', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            StreamBuilder<Map<String, dynamic>?>(
              stream: FlutterBackgroundService().on('update'),
              builder: (context, snapshot) {
                final isActive = snapshot.hasData && snapshot.data!['status'] == 'active';
                return Tooltip(
                  message: isActive ? 'Monitoring Active' : 'Monitoring Stopped',
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: isActive ? Colors.green : Colors.red,
                      shape: BoxShape.circle,
                      boxShadow: [
                        if (isActive)
                          BoxShadow(
                            color: Colors.green.withOpacity(0.5),
                            blurRadius: 4,
                            spreadRadius: 2,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _fetchData(),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await auth.logout();
              if (mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(_errorMessage!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => _fetchData(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _fetchData(),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GreetingCard(
                          caregiverName: auth.currentUser?.name ?? 'Caregiver',
                          patientName: auth.currentUser?.patientName ?? 'Patient',
                        ),
                        const EmergencyAlertBanner(),
                        const SizedBox(height: 16),
                        Consumer<NotificationProvider>(
                          builder: (context, notificationProvider, child) {
                            if (notificationProvider.aiRisks.isEmpty) return const SizedBox.shrink();
                            
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.auto_awesome, size: 18, color: Colors.blue),
                                    const SizedBox(width: 8),
                                    Text(
                                      'AI HEALTH MONITOR',
                                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                        color: Colors.blue,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  height: 100,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: notificationProvider.aiRisks.length,
                                    itemBuilder: (context, index) {
                                      final risk = notificationProvider.aiRisks[index];
                                      return Container(
                                        width: 200,
                                        margin: const EdgeInsets.only(right: 12),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.withOpacity(0.05),
                                          borderRadius: BorderRadius.circular(15),
                                          border: Border.all(color: Colors.blue.withOpacity(0.2)),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              risk.title.replaceAll('_', ' '),
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 4),
                                            Expanded(
                                              child: Text(
                                                risk.message,
                                                style: const TextStyle(fontSize: 11, color: Colors.black54),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Align(
                                              alignment: Alignment.bottomRight,
                                              child: InkWell(
                                                onTap: () => Navigator.pushNamed(context, '/notifications'),
                                                child: const Text(
                                                  'View Details',
                                                  style: TextStyle(color: Colors.blue, fontSize: 10, fontWeight: FontWeight.bold),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 24),
                              ],
                            );
                          },
                        ),
                        if (_healthData != null) ...[
                          FallAlertBanner(show: _healthData!.fallDetected),
                          VitalSignsCard(healthData: _healthData!),
                          const SizedBox(height: 16),
                          LiveLocationCard(healthData: _healthData!),
                        ],
                        const SizedBox(height: 16),
                        if (_deviceInfo != null)
                          WatchStatusCard(deviceInfo: _deviceInfo!),
                        const SizedBox(height: 32),
                        const DailyGoalsSection(),
                        const SizedBox(height: 32),
                        if (_healthData == null && _deviceInfo == null && !_isLoading)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 40),
                              child: Column(
                                children: [
                                  Icon(Icons.monitor_heart_outlined, 
                                    size: 64, 
                                    color: Theme.of(context).colorScheme.outline.withOpacity(0.5)
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No health data or device connected.',
                                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                      color: Theme.of(context).colorScheme.outline
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Ensure the wearable is powered on and synced.',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.outline
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
