import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:provider/provider.dart';
import '../components/fall_alert_overlay.dart';
import '../services/emergency_provider.dart';
import 'home_screen.dart';
import 'activity_screen.dart';
import 'medications_screen.dart';
import 'reports_screen.dart';
import 'appointments_screen.dart';
import 'device_screen.dart';
import 'analytics_screen.dart';
import 'emergency_screen.dart';
import 'location_screen.dart';
import 'notifications_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _isShowingFallOverlay = false;

  @override
  void initState() {
    super.initState();
    _listenForFalls();
    _listenToEmergencyProvider();
    
    // Initial check in case we opened via notification
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<EmergencyProvider>(context, listen: false);
      if (provider.activeEvents.isNotEmpty && !_isShowingFallOverlay) {
        _showFallAlert();
      }
    });
  }

  void _listenToEmergencyProvider() {
    // Also listen to the provider for backend-triggered emergencies
    final provider = Provider.of<EmergencyProvider>(context, listen: false);
    provider.addListener(() {
      if (provider.activeEvents.isNotEmpty && !_isShowingFallOverlay && mounted) {
        _showFallAlert();
      }
    });
  }

  void _listenForFalls() {
    FlutterBackgroundService().on('fallDetected').listen((event) {
      if (!_isShowingFallOverlay && mounted) {
        _showFallAlert();
      }
    });
  }

  void _showFallAlert() {
    setState(() => _isShowingFallOverlay = true);
    final provider = Provider.of<EmergencyProvider>(context, listen: false);
    
    // Try to get the latest active event
    final activeEvent = provider.activeEvents.isNotEmpty ? provider.activeEvents.first : null;
    
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, anim1, anim2) {
        return FallAlertOverlay(
          initialCountdown: provider.emergencyDelay,
          event: activeEvent,
          onDismiss: () {
            setState(() => _isShowingFallOverlay = false);
            Navigator.pop(context);
          },
        );
      },
    );
  }

  final List<Widget> _screens = [
    const HomeScreen(),
    const ActivityScreen(),
    const MedicationsScreen(),
    const ReportsScreen(),
    const AppointmentsScreen(),
    const DeviceScreen(),
    const AnalyticsScreen(),
    const EmergencyScreen(),
    const LocationScreen(),
  ];

  final List<String> _titles = [
    'Home',
    'Activity',
    'Medications',
    'Reports',
    'Appointments',
    'Device Info',
    'Health Analytics',
    'Emergency SOS',
    'Patient Location',
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(_titles[_selectedIndex], 
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false, // Remove default drawer icon
      ),
      drawer: Drawer(
        width: MediaQuery.of(context).size.width * 0.75,
        child: Column(
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.person, size: 40, color: Color(0xFF6750A4)),
                    ),
                    SizedBox(height: 10),
                    Text('CareCircle', 
                      style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _buildDrawerItem(2, Icons.medication_rounded, 'Medications'),
                  _buildDrawerItem(3, Icons.description_rounded, 'Reports'),
                  _buildDrawerItem(4, Icons.calendar_today_rounded, 'Appointments'),
                  _buildDrawerItem(5, Icons.watch_rounded, 'Device Info'),
                  _buildDrawerItem(7, Icons.emergency_rounded, 'Emergency SOS'),
                  _buildDrawerItem(8, Icons.location_on_rounded, 'Patient Location'),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.logout_rounded, color: Colors.red),
                    title: const Text('Logout', style: TextStyle(color: Colors.red)),
                    onTap: () {
                      // Handle logout
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      extendBody: true, // Crucial for floating nav bar look
      bottomNavigationBar: Container(
        height: 80,
        margin: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.4), // Increased transparency
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.white.withOpacity(0.2), // Light glass edge
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 30,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildNavItem(0, Icons.home_rounded, Icons.home_outlined),
                  _buildNavItem(1, Icons.directions_run_rounded, Icons.directions_run_outlined),
                  _buildNavItem(6, Icons.analytics_rounded, Icons.analytics_outlined),
                  // Drawer Trigger
                  IconButton(
                    icon: const Icon(Icons.menu_rounded, size: 28),
                    color: Colors.black87, // Darkened icon for contrast
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData selectedIcon, IconData unselectedIcon) {
    final isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () => _onItemTapped(index),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).colorScheme.primary.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          isSelected ? selectedIcon : unselectedIcon,
          size: 28,
          color: isSelected ? Theme.of(context).colorScheme.primary : Colors.black.withAlpha(180), // Darker icon
        ),
      ),
    );
  }

  Widget _buildDrawerItem(int index, IconData icon, String label) {
    return ListTile(
      leading: Icon(icon, color: _selectedIndex == index ? Theme.of(context).colorScheme.primary : null),
      title: Text(label, style: TextStyle(
        fontWeight: _selectedIndex == index ? FontWeight.bold : FontWeight.normal,
        color: _selectedIndex == index ? Theme.of(context).colorScheme.primary : null,
      )),
      selected: _selectedIndex == index,
      onTap: () {
        _onItemTapped(index);
        Navigator.pop(context); // Close drawer
      },
    );
  }
}
