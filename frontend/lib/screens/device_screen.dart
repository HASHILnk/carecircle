import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import '../models/geofence_model.dart';
import '../models/device_model.dart';
import '../models/health_model.dart';
import '../services/api_service.dart';
import 'zone_picker_screen.dart';

class DeviceScreen extends StatefulWidget {
  const DeviceScreen({super.key});

  @override
  State<DeviceScreen> createState() => _DeviceScreenState();
}

class _DeviceScreenState extends State<DeviceScreen> {
  PatientDeviceInfo? _deviceInfo;
  HealthData? _healthData;
  List<GeofenceZone> _zones = [];
  bool _isLoading = true;
  String? _errorMessage;
  final int _patientId = 1;

  // Sync settings
  bool _syncHeartRate = true;
  bool _syncLocation = false;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final info = await apiService.getDeviceInfo(_patientId);
      final health = await apiService.getHealthData(_patientId);
      final zones = await apiService.getGeofenceZones(_patientId);

      if (mounted) {
        setState(() {
          _deviceInfo = info;
          _healthData = health;
          _zones = zones;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load device data';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOutside = _zones.any((z) => z.active && !_isSafe(z));

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: RefreshIndicator(
        onRefresh: _fetchData,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            _buildAppBar(theme, isOutside),
            SliverToBoxAdapter(
              child: _isLoading
                  ? const SizedBox(
                      height: 300,
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : AnimationLimiter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isOutside) _buildEmergencyStatus(theme),
                            _buildSectionHeader(theme, 'Active Health Metrics'),
                            const SizedBox(height: 20),
                            _buildMetricsGrid(theme),
                            const SizedBox(height: 40),
                            _buildSectionHeader(theme, 'System Connectivity'),
                            const SizedBox(height: 20),
                            _buildSyncCard(theme),
                            const SizedBox(height: 40),
                            _buildSectionHeader(theme, 'Safety Zones', trailing: _addZoneButton(theme)),
                            const SizedBox(height: 16),
                            _buildGeofenceList(theme),
                            const SizedBox(height: 60),
                            _buildFooterInfo(theme),
                            const SizedBox(height: 100),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(ThemeData theme, bool isOutside) {
    final batteryLevel = _deviceInfo?.batteryLevel ?? 85;
    final isOnline = _deviceInfo?.isConnected ?? true;

    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      stretch: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: theme.colorScheme.primary,
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground, StretchMode.blurBackground],
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                theme.colorScheme.primary,
                theme.colorScheme.primary.withOpacity(0.8),
              ],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(),
                  Icon(Icons.watch, size: 60, color: Colors.white.withOpacity(0.6)),
                  const SizedBox(height: 12),
                  Text(
                    _deviceInfo?.deviceName ?? 'CareCircle Watch Pro',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold, letterSpacing: -1),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isOnline ? Colors.greenAccent : Colors.redAccent,
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: (isOnline ? Colors.greenAccent : Colors.redAccent).withOpacity(0.5), blurRadius: 4, spreadRadius: 1)],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isOnline ? 'LIVE CONNECTION' : 'SYSTEM OFFLINE',
                        style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildBatteryIndicator(batteryLevel),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ),
        title: null, // Title removed for cleaner minimalist look
      ),
    );
  }

  Widget _buildBatteryIndicator(int level) {
    Color batteryColor = level > 25 ? Colors.greenAccent : (level > 10 ? Colors.orangeAccent : Colors.redAccent);
    return Container(
      width: 140,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.bolt, color: batteryColor, size: 14),
              const SizedBox(width: 4),
              Text('$level%', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(width: 4),
              const Text('CHARGED', style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 4,
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: level / 100,
                backgroundColor: Colors.transparent,
                valueColor: AlwaysStoppedAnimation<Color>(batteryColor),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyStatus(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 32),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.red.shade50.withOpacity(0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.red, size: 28),
          const SizedBox(width: 20),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('CRITICAL: GEOFENCE BREACH', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 10, letterSpacing: 1)),
                SizedBox(height: 4),
                Text('Patient is outside defined safety boundaries.', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title, {Widget? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey.shade400, letterSpacing: 0.5)),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildMetricsGrid(ThemeData theme) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.25,
      children: [
        _buildMetricCard(theme, 'HEART RATE', '${_healthData?.heartRate ?? "--"}', 'BPM', Icons.favorite_rounded, Colors.redAccent),
        _buildMetricCard(theme, 'OXYGEN', '${_healthData?.oxygenLevel != null && _healthData!.oxygenLevel > 0 ? _healthData!.oxygenLevel.toInt() : "--"}', '%', Icons.water_drop_rounded, Colors.blueAccent),
        _buildMetricCard(theme, 'TEMPERATURE', '${_healthData?.temperature != null && _healthData!.temperature > 0 ? _healthData!.temperature.toStringAsFixed(1) : "--"}', '°C', Icons.thermostat_rounded, Colors.orangeAccent),
        _buildMetricCard(theme, 'DAILY STEPS', '${_healthData?.stepCount ?? "--"}', 'STEPS', Icons.directions_walk_rounded, Colors.tealAccent),
      ],
    );
  }

  Widget _buildMetricCard(ThemeData theme, String label, String value, String unit, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color.withOpacity(0.6), size: 20),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: -1)),
                const SizedBox(width: 4),
                Text(unit, style: TextStyle(fontSize: 10, color: Colors.grey.shade400, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        ],
      ),
    );
  }

  Widget _buildSyncCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _syncNow,
            icon: Icon(Icons.sync_rounded, size: 18, color: theme.colorScheme.primary),
            label: Text('MANUAL SYNC • ${_deviceInfo?.lastSyncTime ?? "Just now"}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1, color: theme.colorScheme.primary)),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              backgroundColor: theme.colorScheme.primary.withOpacity(0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 12),
          _buildToggleItem('Automated Vitals Update', _syncHeartRate, (v) => setState(() => _syncHeartRate = v)),
          _buildToggleItem('GPS Tracking Service', _syncLocation, (v) => setState(() => _syncLocation = v)),
        ],
      ),
    );
  }

  Widget _buildToggleItem(String title, bool value, Function(bool) onChanged) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      activeColor: Theme.of(context).colorScheme.primary,
    );
  }

  Widget _addZoneButton(ThemeData theme) {
    return Container(
      height: 32,
      child: OutlinedButton(
        onPressed: _addZone,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          side: BorderSide(color: theme.colorScheme.primary.withOpacity(0.2)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: Text('NEW ZONE', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
      ),
    );
  }

  Widget _buildGeofenceList(ThemeData theme) {
    if (_zones.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.grey.shade50.withOpacity(0.5),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Column(
          children: [
            Icon(Icons.location_off_rounded, color: Colors.grey.shade300, size: 32),
            const SizedBox(height: 16),
            Text('No zones active', style: TextStyle(color: Colors.grey.shade400, fontSize: 12, fontWeight: FontWeight.w500)),
          ],
        ),
      );
    }

    return Column(
      children: _zones.map((zone) => _buildZoneTile(theme, zone)).toList(),
    );
  }

  Widget _buildZoneTile(ThemeData theme, GeofenceZone zone) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        leading: Icon(Icons.circle, color: zone.active ? Colors.redAccent.withOpacity(0.6) : Colors.grey.shade300, size: 12),
        title: Text(zone.zoneName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text('${zone.radius.toInt()}m safety radius', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Switch(value: zone.active, onChanged: (v) => _toggleZone(zone, v), activeColor: Colors.redAccent),
            IconButton(
              icon: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
              onPressed: () => _editZone(zone),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterInfo(ThemeData theme) {
    return Center(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(10)),
            child: const Text('STABLE FIRMWARE v2.4.1', style: TextStyle(fontSize: 8, color: Colors.grey, fontWeight: FontWeight.bold, letterSpacing: 1)),
          ),
          const SizedBox(height: 8),
          const Text('CARECIRCLE HUB • SECURE ENCRYPTION ENABLED', style: TextStyle(fontSize: 8, color: Colors.grey, letterSpacing: 0.5)),
        ],
      ),
    );
  }

  // PRESERVED LOGIC
  bool _isSafe(GeofenceZone zone) {
    if (_healthData == null) return true;
    const double p = 0.017453292519943295;
    final double a = 0.5 - math.cos((zone.latitude - _healthData!.latitude) * p) / 2 +
        math.cos(_healthData!.latitude * p) * math.cos(zone.latitude * p) *
        (1 - math.cos((zone.longitude - _healthData!.longitude) * p)) / 2;
    return (12742000 * math.asin(math.sqrt(a))) <= zone.radius;
  }

  Future<void> _syncNow() async {
    try {
      final success = await Provider.of<ApiService>(context, listen: false).syncDeviceData(_patientId);
      if (success) {
        _fetchData();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sync Successful'), behavior: SnackBarBehavior.floating));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sync Error'), behavior: SnackBarBehavior.floating));
    }
  }

  void _addZone() async {
    final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => ZonePickerScreen(initialLocation: _healthData)));
    if (result != null && mounted) _saveNewZone(result);
  }

  void _editZone(GeofenceZone zone) async {
    final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => ZonePickerScreen(existingZone: zone)));
    if (result != null && mounted) _updateExistingZone(zone.id, result);
  }

  Future<void> _saveNewZone(Map<String, dynamic> data) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    data['patient_id'] = _patientId;
    final success = await apiService.saveGeofenceZone(data);
    if (success && mounted) {
      _fetchData();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Safe zone created'), behavior: SnackBarBehavior.floating));
    }
  }

  Future<void> _updateExistingZone(int zoneId, Map<String, dynamic> data) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    data['patient_id'] = _patientId;
    final success = await apiService.updateGeofenceZone(zoneId, data);
    if (success && mounted) {
      _fetchData();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Safe zone updated'), behavior: SnackBarBehavior.floating));
    }
  }

  Future<void> _toggleZone(GeofenceZone zone, bool val) async {
    final success = await Provider.of<ApiService>(context, listen: false).updateGeofenceZone(zone.id, {'active': val});
    if (success) _fetchData();
  }

  Future<void> _deleteZone(int id) async {
    final success = await Provider.of<ApiService>(context, listen: false).deleteGeofenceZone(id);
    if (success) _fetchData();
  }
}

class AnimationLimiter extends StatelessWidget {
  final Widget child;
  const AnimationLimiter({super.key, required this.child});
  @override
  Widget build(BuildContext context) => child; // Placeholder for actual animation provider if needed
}
