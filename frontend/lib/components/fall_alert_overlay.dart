import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:audioplayers/audioplayers.dart';
import '../models/emergency_event_model.dart';
import '../services/emergency_provider.dart';

class FallAlertOverlay extends StatefulWidget {
  final int initialCountdown;
  final EmergencyEvent? event;
  final VoidCallback onDismiss;

  const FallAlertOverlay({
    super.key,
    required this.initialCountdown,
    this.event,
    required this.onDismiss,
  });

  @override
  State<FallAlertOverlay> createState() => _FallAlertOverlayState();
}

class _FallAlertOverlayState extends State<FallAlertOverlay> with SingleTickerProviderStateMixin {
  late int _secondsRemaining;
  Timer? _timer;
  late AnimationController _pulseController;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _secondsRemaining = widget.initialCountdown;
    _startTimer();
    _playAlarm();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  Future<void> _playAlarm() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(AssetSource('audio/sound.mp3'));
    } catch (e) {
      debugPrint('Error playing alarm: $e');
    }
  }

  Future<void> _stopAlarm() async {
    await _audioPlayer.stop();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        _timer?.cancel();
        await _stopAlarm();
        
        // TRIGGER THE CALL
        final provider = Provider.of<EmergencyProvider>(context, listen: false);
        await provider.callPrimaryContact();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _handleImOk() async {
    await _stopAlarm();
    final provider = Provider.of<EmergencyProvider>(context, listen: false);
    await provider.cancelAlert();
    widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.9),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              FadeTransition(
                opacity: _pulseController.drive(CurveTween(curve: Curves.easeInOut)),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.red, width: 4),
                  ),
                  child: const Icon(Icons.warning_amber_rounded, size: 80, color: Colors.red),
                ),
              ),
              const SizedBox(height: 30),
              const Text(
                'FALL DETECTED!',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.red, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 2),
              ),
              const SizedBox(height: 16),
              const Text(
                'Emergency services will be called in:',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 24),
              Text(
                '$_secondsRemaining',
                style: const TextStyle(color: Colors.white, fontSize: 100, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'SECONDS',
                style: TextStyle(color: Colors.white38, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 4),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 70,
                child: ElevatedButton(
                  onPressed: _handleImOk,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.red,
                    elevation: 10,
                    shadowColor: Colors.white.withOpacity(0.3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_rounded, size: 28),
                      SizedBox(width: 12),
                      Text("I'M OK, CANCEL", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => _makeEmergencyCall('108'),
                child: const Text(
                  "CALL NOW (EMERGENCY)",
                  style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Future<void> _makeEmergencyCall(String number) async {
    await FlutterPhoneDirectCaller.callNumber(number);
  }
}
