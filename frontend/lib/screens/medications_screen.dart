import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/medication_model.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';

class MedicationsScreen extends StatefulWidget {
  const MedicationsScreen({super.key});

  @override
  State<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends State<MedicationsScreen> {
  List<Medication> _medications = [];
  List<MedicationSchedule> _todaySchedules = [];
  double _adherence = 0.0;
  bool _isLoading = true;
  String? _errorMessage;
  bool _bannerDismissed = false;
  final int _patientId = 1; // In a real app, this would come from a selected patient context
  StreamSubscription<NotificationResponse>? _notificationSubscription;

  @override
  void initState() {
    super.initState();
    _loadData();
    _setupNotificationListener();
  }

  void _setupNotificationListener() {
    _notificationSubscription = NotificationService().selectNotificationStream.listen((response) {
      if (response.actionId == 'mark_taken' && response.payload != null) {
        final scheduleId = int.tryParse(response.payload!);
        if (scheduleId != null) {
          _handleTakeMedication(scheduleId);
        }
      }
    });
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      
      // Load all necessary info in parallel
      final results = await Future.wait([
        apiService.getMedications(_patientId),
        apiService.getTodaysSchedules(_patientId),
        apiService.getMedicationHistory(_patientId),
      ]);

      if (mounted) {
        setState(() {
          _medications = results[0] as List<Medication>;
          _todaySchedules = results[1] as List<MedicationSchedule>;
          _adherence = (results[2] as Map<String, dynamic>)['adherence']['percentage'] / 100.0;
          _isLoading = false;
        });
        _syncNotifications();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load medication data. Please try again.';
        });
      }
    }
  }

  Future<void> _syncNotifications() async {
    try {
      final notificationService = NotificationService();
      int scheduledCount = 0;

      for (var schedule in _todaySchedules) {
        if (schedule.status == 'UPCOMING' && schedule.scheduledTime.isAfter(DateTime.now())) {
          final med = _medications.firstWhere(
            (m) => m.id == schedule.medicationId, 
            orElse: () => Medication(id: 0, medicineName: 'Unknown', dosage: '', frequency: '', startDate: DateTime.now(), isReminderEnabled: false)
          );
          
          await notificationService.scheduleMedicationReminder(
            id: schedule.id,
            title: 'Medication Reminder',
            body: 'Time to take ${med.medicineName} (${med.dosage})',
            scheduledTime: schedule.scheduledTime,
            payload: schedule.id.toString(),
          );
          scheduledCount++;
          debugPrint('🔔 Scheduled notification for ${med.medicineName} at ${schedule.scheduledTime}');
        }
      }
      debugPrint('✅ Sync complete: $scheduledCount notifications scheduled.');
    } catch (e) {
      debugPrint('❌ Error syncing notifications: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: HSLColor.fromColor(colorScheme.surface).withLightness(0.98).toColor(),
      appBar: AppBar(
        title: const Text('Medications', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24)),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadData,
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.refresh, color: colorScheme.primary, size: 20),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: colorScheme.error),
                      const SizedBox(height: 16),
                      Text(_errorMessage!, style: const TextStyle(fontSize: 16)),
                      const SizedBox(height: 24),
                      ElevatedButton(onPressed: _loadData, child: const Text('Retry')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.all(20),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _buildAdherenceCard(context),
                            const SizedBox(height: 32),
                            _buildSectionHeader('Today\'s Routine', Icons.calendar_today_outlined),
                            const SizedBox(height: 16),
                            _buildTodayRoutine(),
                            const SizedBox(height: 32),
                            _buildSectionHeader('My Medications', Icons.medication_outlined),
                            const SizedBox(height: 16),
                            _buildMedicationList(),
                            const SizedBox(height: 100),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90),
        child: FloatingActionButton.extended(
          onPressed: () => _showAddMedicationForm(),
          label: const Text('Add Medication', style: TextStyle(fontWeight: FontWeight.bold)),
          icon: const Icon(Icons.add_rounded),
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Theme.of(context).colorScheme.onPrimary,
          elevation: 4,
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildAdherenceCard(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primary,
            HSLColor.fromColor(colorScheme.primary).withLightness(0.4).toColor(),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Adherence Health',
                  style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                Text(
                  _adherence >= 0.8 ? 'Excellent Progress!' : _adherence >= 0.5 ? 'Good Progress' : 'Need Attention',
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  '${(_adherence * 100).toInt()}% of medications taken on time',
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                height: 70,
                width: 70,
                child: CircularProgressIndicator(
                  value: _adherence,
                  strokeWidth: 8,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              Text(
                '${(_adherence * 100).toInt()}%',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTodayRoutine() {
    if (_todaySchedules.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: const Center(
          child: Text('No medications scheduled for today.', style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    final hasMissed = _todaySchedules.any((s) => s.status != 'TAKEN' && s.scheduledTime.isBefore(DateTime.now()));

    return Column(
      children: [
        if (hasMissed && !_bannerDismissed)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red.shade100),
            ),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded, color: Colors.red.shade700, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Missed doses detected. Please take them now.',
                    style: TextStyle(color: Colors.red.shade900, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _bannerDismissed = true),
                  icon: const Icon(Icons.close, size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  color: Colors.red.shade700,
                ),
              ],
            ),
          ),
        ..._todaySchedules.map((schedule) => _buildRoutineItem(schedule)).toList(),
      ],
    );
  }

  Widget _buildRoutineItem(MedicationSchedule schedule) {
    final med = _medications.firstWhere((m) => m.id == schedule.medicationId, orElse: () => Medication(id: 0, medicineName: 'Unknown', dosage: '', frequency: '', startDate: DateTime.now(), endDate: DateTime.now(), isReminderEnabled: false));
    final timeStr = DateFormat('hh:mm a').format(schedule.scheduledTime);
    final isTaken = schedule.status == 'TAKEN';
    final isPast = schedule.scheduledTime.isBefore(DateTime.now());
    final isDue = !isTaken && isPast;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isDue ? Colors.red.shade100 : Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isTaken ? Colors.green.shade50 : isDue ? Colors.red.shade50 : Colors.blue.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isTaken ? Icons.check_circle_rounded : Icons.access_time_rounded,
              color: isTaken ? Colors.green : isDue ? Colors.red : Colors.blue,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  med.medicineName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    decoration: isTaken ? TextDecoration.lineThrough : null,
                    color: isTaken ? Colors.grey : Colors.black87,
                  ),
                ),
                Text(
                  '${med.dosage} • $timeStr',
                  style: TextStyle(color: Colors.grey[600], fontSize: 13),
                ),
              ],
            ),
          ),
          if (!isTaken && schedule.status != 'SKIPPED')
            Column(
              children: [
                ElevatedButton(
                  onPressed: () => _handleTakeMedication(schedule.id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDue ? Colors.red : Colors.blue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    minimumSize: const Size(80, 40),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(isDue ? 'DUE' : 'TAKE'),
                ),
                TextButton(
                  onPressed: () => _handleSkipMedication(schedule.id),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey[600],
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(80, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Skip', style: TextStyle(fontSize: 12)),
                ),
              ],
            )
          else if (schedule.status == 'SKIPPED')
             const Text('SKIPPED', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 13))
          else
            const Icon(Icons.done_all_rounded, color: Colors.green, size: 24),
        ],
      ),
    );
  }

  Widget _buildMedicationList() {
    if (_medications.isEmpty) return const SizedBox.shrink();

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _medications.length,
      itemBuilder: (context, index) {
        final med = _medications[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            leading: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.medication, color: Theme.of(context).colorScheme.primary),
            ),
            title: Text(med.medicineName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Text('${med.dosage} • ${med.frequency}', style: TextStyle(color: Colors.grey[600])),
            trailing: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onSelected: (val) {
                if (val == 'edit') {
                   _showEditForm(med);
                } else if (val == 'delete') {
                  _handleDeleteMedication(med);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 18), SizedBox(width: 8), Text('Edit')])),
                const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, size: 18, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))])),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- ACTIONS ---

  Future<void> _handleTakeMedication(int scheduleId) async {
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final success = await apiService.takeMedication(scheduleId);
      if (success) {
        _loadData(); // Refresh to show taken status and updated adherence
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to record medication intake.')));
    }
  }

  Future<void> _handleSkipMedication(int scheduleId) async {
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final success = await apiService.skipMedication(scheduleId);
      if (success) {
        _loadData();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to skip medication.')));
    }
  }

  Future<void> _handleDeleteMedication(Medication med) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Medication'),
        content: Text('Are you sure you want to delete ${med.medicineName}? This will remove all future schedules.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true), 
            child: const Text('Delete', style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final apiService = Provider.of<ApiService>(context, listen: false);
        final success = await apiService.deleteMedication(med.id);
        if (success) _loadData();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to delete medication.')));
      }
    }
  }

  // --- FORMS ---

  void _showAddMedicationForm() {
    final nameController = TextEditingController();
    final dosageController = TextEditingController();
    final notesController = TextEditingController();
    String frequency = '1 time daily';
    List<TimeOfDay> selectedTimes = [const TimeOfDay(hour: 8, minute: 0)];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('New Medication', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: Colors.grey[100], shape: BoxShape.circle),
                          child: const Icon(Icons.close, size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: nameController,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      labelText: 'Medicine Name',
                      hintText: 'e.g. Paracetamol',
                      prefixIcon: const Icon(Icons.medication_rounded),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: dosageController,
                    decoration: InputDecoration(
                      labelText: 'Dosage',
                      hintText: '500mg',
                      prefixIcon: const Icon(Icons.science_rounded),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: frequency,
                    decoration: InputDecoration(
                      labelText: 'Frequency',
                      prefixIcon: const Icon(Icons.repeat_rounded),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                    items: ['1 time daily', '2 times daily', '3 times daily', '4 times daily']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14))))
                        .toList(),
                    onChanged: (val) => setModalState(() => frequency = val!),
                  ),
                  const SizedBox(height: 24),
                  const Text('Reminder Times', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...selectedTimes.asMap().entries.map((entry) {
                        final index = entry.key;
                        final time = entry.value;
                        return Chip(
                          label: Text(time.format(context), style: const TextStyle(fontWeight: FontWeight.bold)),
                          backgroundColor: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted: selectedTimes.length > 1 ? () => setModalState(() => selectedTimes.removeAt(index)) : null,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        );
                      }),
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 18),
                        label: const Text('Add Time'),
                        onPressed: () async {
                          final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                          if (time != null) setModalState(() => selectedTimes.add(time));
                        },
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Notes',
                      hintText: 'e.g. Take after food',
                      prefixIcon: const Icon(Icons.notes_rounded),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (nameController.text.isEmpty) return;
                        
                        final apiService = Provider.of<ApiService>(context, listen: false);
                        final preferredTimes = selectedTimes.map((t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}').join(',');

                        final success = await apiService.saveMedication({
                          'patient_id': _patientId,
                          'medicine_name': nameController.text,
                          'dosage': dosageController.text,
                          'frequency': frequency,
                          'start_date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
                          'preferred_times': preferredTimes,
                          'reminder_enabled': true,
                          'notes': notesController.text,
                        });
                        
                        if (success && mounted) {
                          _loadData();
                          Navigator.pop(context);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: const Text('Create Schedule', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showEditForm(Medication med) {
    final nameController = TextEditingController(text: med.medicineName);
    final dosageController = TextEditingController(text: med.dosage);
    final notesController = TextEditingController(text: med.notes ?? '');
    String frequency = med.frequency;
    List<TimeOfDay> selectedTimes = med.preferredTimes != null 
        ? med.preferredTimes!.split(',').map((t) {
            final parts = t.split(':');
            return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
          }).toList()
        : [const TimeOfDay(hour: 8, minute: 0)];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Update Medication', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: Colors.grey[100], shape: BoxShape.circle),
                          child: const Icon(Icons.close, size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: nameController,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      labelText: 'Medicine Name',
                      prefixIcon: const Icon(Icons.medication_rounded),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: dosageController,
                    decoration: InputDecoration(
                      labelText: 'Dosage',
                      prefixIcon: const Icon(Icons.science_rounded),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: frequency,
                    decoration: InputDecoration(
                      labelText: 'Frequency',
                      prefixIcon: const Icon(Icons.repeat_rounded),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                    items: ['1 time daily', '2 times daily', '3 times daily', '4 times daily']
                        .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14))))
                        .toList(),
                    onChanged: (val) => setModalState(() => frequency = val!),
                  ),
                  const SizedBox(height: 24),
                  const Text('Reminder Times', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...selectedTimes.asMap().entries.map((entry) {
                        final index = entry.key;
                        final time = entry.value;
                        return Chip(
                          label: Text(time.format(context), style: const TextStyle(fontWeight: FontWeight.bold)),
                          backgroundColor: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
                          deleteIcon: const Icon(Icons.close, size: 16),
                          onDeleted: selectedTimes.length > 1 ? () => setModalState(() => selectedTimes.removeAt(index)) : null,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        );
                      }),
                      ActionChip(
                        avatar: const Icon(Icons.add, size: 18),
                        label: const Text('Add Time'),
                        onPressed: () async {
                          final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
                          if (time != null) setModalState(() => selectedTimes.add(time));
                        },
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Notes',
                      prefixIcon: const Icon(Icons.notes_rounded),
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () async {
                        final apiService = Provider.of<ApiService>(context, listen: false);
                        final preferredTimes = selectedTimes.map((t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}').join(',');

                        final success = await apiService.updateMedication(med.id, {
                          'patient_id': _patientId,
                          'medicine_name': nameController.text,
                          'dosage': dosageController.text,
                          'frequency': frequency,
                          'start_date': DateFormat('yyyy-MM-dd').format(med.startDate),
                          'end_date': med.endDate != null ? DateFormat('yyyy-MM-dd').format(med.endDate!) : null,
                          'preferred_times': preferredTimes,
                          'reminder_enabled': med.isReminderEnabled,
                          'notes': notesController.text,
                        });
                        
                        if (success && mounted) {
                          _loadData();
                          Navigator.pop(context);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: const Text('Update Schedule', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
