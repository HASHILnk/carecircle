import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:permission_handler/permission_handler.dart';
import 'services/auth_service.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';
import 'services/background_monitor_service.dart' as bg;
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/main_screen.dart';
import 'screens/activity_screen.dart';
import 'services/emergency_provider.dart';
import 'services/activity_provider.dart';
import 'screens/emergency_screen.dart';
import 'screens/location_screen.dart';
import 'services/notification_provider.dart';
import 'screens/notifications_screen.dart';
import 'services/connectivity_service.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint("Handling a background message: ${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase (wrapped in try-catch as config files might be missing)
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase initialization skipped: $e');
  }

  // Request Permissions for Background Service
  await _requestPermissions();

  // Initialize Background Monitoring Service
  await bg.initializeService();

  final authService = AuthService();
  await authService.tryAutoLogin();
  await NotificationService().init();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authService),
        ProxyProvider<AuthService, ApiService>(
          update: (_, auth, __) => ApiService(auth),
        ),
        ChangeNotifierProxyProvider<ApiService, EmergencyProvider>(
          create: (context) => EmergencyProvider(
            Provider.of<ApiService>(context, listen: false),
            Provider.of<AuthService>(context, listen: false).currentUser?.patientId ?? 1,
          ),
          update: (context, api, previous) => EmergencyProvider(
            api, 
            Provider.of<AuthService>(context, listen: false).currentUser?.patientId ?? 1
          ),
        ),
        ChangeNotifierProxyProvider<ApiService, NotificationProvider>(
          create: (context) => NotificationProvider(
            Provider.of<ApiService>(context, listen: false),
            Provider.of<AuthService>(context, listen: false).currentUser?.patientId ?? 1,
          ),
          update: (context, api, previous) => NotificationProvider(
            api, 
            Provider.of<AuthService>(context, listen: false).currentUser?.patientId ?? 1
          ),
        ),
        ChangeNotifierProxyProvider<ApiService, ActivityProvider>(
          create: (context) => ActivityProvider(
            Provider.of<ApiService>(context, listen: false),
            Provider.of<AuthService>(context, listen: false).currentUser?.patientId ?? 1,
          ),
          update: (context, api, previous) => ActivityProvider(
            api, 
            Provider.of<AuthService>(context, listen: false).currentUser?.patientId ?? 1
          ),
        ),
        ChangeNotifierProvider(create: (_) => ConnectivityService()),
      ],
      child: const CareCircleApp(),
    ),
  );
}

class CareCircleApp extends StatelessWidget {
  const CareCircleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CareCircle',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          primary: const Color(0xFF6750A4),
          secondary: const Color(0xFF625B71),
          surface: const Color(0xFFFFFBFE),
        ),
        textTheme: GoogleFonts.outfitTextTheme(
          Theme.of(context).textTheme,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
        ),
      ),
      initialRoute: Provider.of<AuthService>(context, listen: false).isAuthenticated
          ? '/main'
          : '/login',
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const HomeScreen(),
        '/main': (context) => const MainScreen(),
        '/activity': (context) => const ActivityScreen(),
        '/emergency': (context) => const EmergencyScreen(),
        '/location': (context) => const LocationScreen(),
        '/notifications': (context) => const NotificationsScreen(),
      },
      builder: (context, child) {
        return Stack(
          children: [
            child!,
            Consumer<ConnectivityService>(
              builder: (context, connectivity, _) {
                if (connectivity.isOnline) return const SizedBox.shrink();
                return Positioned(
                  top: MediaQuery.of(context).padding.top,
                  left: 0,
                  right: 0,
                  child: Material(
                    color: Colors.red,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.wifi_off, color: Colors.white, size: 16),
                          SizedBox(width: 8),
                          Text(
                            'No Internet Connection',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

Future<void> _requestPermissions() async {
  await [
    Permission.notification,
    Permission.locationAlways,
    Permission.ignoreBatteryOptimizations,
  ].request();
}
