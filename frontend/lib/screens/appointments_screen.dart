import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/appointment_model.dart';
import '../services/api_service.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Appointment> _upcomingAppointments = [];
  List<Appointment> _recentAppointments = [];
  bool _isLoading = true;
  String? _errorMessage;
  final int _patientId = 1;
  final String _emergencyNumber = '+1-800-CARE-911';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final upcoming = await apiService.getAppointments(_patientId);
      final recent = await apiService.getAppointmentHistory(_patientId);
      
      if (mounted) {
        setState(() {
          _upcomingAppointments = upcoming;
          _recentAppointments = recent;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching appointments: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Unable to sync appointments. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar(),
          if (_isLoading)
            const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
          else if (_errorMessage != null)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline_rounded, size: 48, color: Colors.red[300]),
                    const SizedBox(height: 16),
                    Text(_errorMessage!, style: const TextStyle(color: Colors.grey)),
                    TextButton(onPressed: _fetchData, child: const Text('RETRY')),
                  ],
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 120), // Increased bottom padding for FAB/Navbar
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatsRow(),
                    const SizedBox(height: 24),
                    _buildCategoryHeader('Next Appointment'),
                    const SizedBox(height: 12),
                    _buildHeroAppointment(),
                    const SizedBox(height: 32),
                    _buildTabs(),
                    const SizedBox(height: 16),
                    _buildAppointmentList(),
                    const SizedBox(height: 32),
                    _buildEmergencyCard(),
                  ],
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: Container(
        margin: const EdgeInsets.only(bottom: 100), // Push FAB above the floating navigation bar
        child: FloatingActionButton.extended(
          onPressed: _showBookingForm,
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          elevation: 4,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Book Appointment', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: const Color(0xFFF8FAFC),
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
        title: Text(
          'Healthcare Planner',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.bold,
            color: Colors.black,
            fontSize: 22,
          ),
        ),
      ),
      actions: [
        IconButton(
          onPressed: _fetchData,
          icon: const Icon(Icons.refresh_rounded, color: Colors.black),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildStatsRow() {
    final upcomingCount = _upcomingAppointments.length;
    final historyCount = _recentAppointments.length;

    return Row(
      children: [
        _buildMiniStat('Active', upcomingCount.toString(), Colors.blue),
        const SizedBox(width: 12),
        _buildMiniStat('Completed', historyCount.toString(), Colors.green),
        const SizedBox(width: 12),
        _buildMiniStat('Week', _countThisWeek().toString(), Colors.purple),
      ],
    );
  }

  Widget _buildMiniStat(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.1)),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[500], fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryHeader(String title) {
    return Text(
      title,
      style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
    );
  }

  Widget _buildHeroAppointment() {
    if (_upcomingAppointments.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          children: [
            Icon(Icons.calendar_today_rounded, color: Colors.grey[300], size: 40),
            const SizedBox(height: 12),
            const Text('No upcoming visits', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
          ],
        ),
      );
    }

    final next = _upcomingAppointments.first;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[700]!, Colors.blue[900]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  next.typeString.toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
                ),
              ),
              const Icon(Icons.star_rounded, color: Colors.white70, size: 20),
            ],
          ),
          const SizedBox(height: 20),
          Text(next.doctorName, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          Text(next.specialty ?? 'Medical Specialist', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 16)),
          const SizedBox(height: 24),
          Row(
            children: [
              Icon(Icons.access_time_rounded, color: Colors.white.withOpacity(0.7), size: 18),
              const SizedBox(width: 8),
              Text(
                '${DateFormat('MMM d').format(next.date)} • ${next.time}',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => next.isVirtual ? _joinConsultation(next.consultationLink) : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.blue[900],
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
                child: Text(next.isVirtual ? 'JOIN' : 'CHECK-IN'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(14),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))],
        ),
        labelColor: Colors.black,
        unselectedLabelColor: Colors.grey[600],
        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        tabs: const [Tab(text: 'SCHEDULED'), Tab(text: 'HISTORY')],
        onTap: (index) => setState(() {}),
      ),
    );
  }

  Widget _buildAppointmentList() {
    final list = _tabController.index == 0 ? _upcomingAppointments : _recentAppointments;
    
    if (list.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            _tabController.index == 0 ? 'No upcoming appointments' : 'No past records',
            style: TextStyle(color: Colors.grey[400]),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final a = list[index];
        return _buildAppointmentItem(a);
      },
    );
  }

  Widget _buildAppointmentItem(Appointment a) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey[100]!),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (a.isVirtual ? Colors.orange : Colors.blue).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              a.isVirtual ? Icons.videocam_rounded : Icons.location_on_rounded,
              color: a.isVirtual ? Colors.orange : Colors.blue,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.doctorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text(a.specialty ?? 'General', style: TextStyle(color: Colors.grey[500], fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                DateFormat('MMM d').format(a.date),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              Text(a.time, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
            ],
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => _showAppointmentDetails(a),
            icon: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEBEB),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.red[100]!),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                child: const Icon(Icons.emergency_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Need Urgent Care?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red)),
                    Text('Direct line to emergency support', style: TextStyle(fontSize: 12, color: Colors.redAccent)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _callEmergency,
              icon: const Icon(Icons.phone_in_talk_rounded),
              label: const Text('CALL SUPPORT NOW', style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _countThisWeek() {
    final now = DateTime.now();
    final weekEnd = now.add(const Duration(days: 7));
    return _upcomingAppointments.where((a) => a.date.isAfter(now) && a.date.isBefore(weekEnd)).length;
  }

  // --- ACTIONS ---

  void _showAppointmentDetails(Appointment a) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 24),
            Row(
              children: [
                Text('Appointment Details', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(8)),
                  child: Text(a.status.toUpperCase(), style: TextStyle(color: Colors.blue[700], fontWeight: FontWeight.bold, fontSize: 10)),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildDetailItem(Icons.person_rounded, 'Doctor', a.doctorName),
            _buildDetailItem(Icons.medical_services_rounded, 'Specialty', a.specialty ?? 'General Medicine'),
            _buildDetailItem(Icons.calendar_today_rounded, 'Date', DateFormat('EEEE, MMMM d, yyyy').format(a.date)),
            _buildDetailItem(Icons.access_time_rounded, 'Time', a.time),
            _buildDetailItem(Icons.location_on_rounded, 'Location', a.location ?? (a.isVirtual ? 'Virtual Link' : 'Main Hospital')),
            if (a.summary != null) _buildDetailItem(Icons.description_rounded, 'Notes', a.summary!),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _rescheduleAppointment(a);
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text('RESCHEDULE'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      if (a.isVirtual) _joinConsultation(a.consultationLink);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(a.isVirtual ? 'JOIN MEETING' : 'CHECK-IN'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey[400]),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showBookingForm() {
    final doctorController = TextEditingController();
    final specialtyController = TextEditingController();
    final locationController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay selectedTime = const TimeOfDay(hour: 9, minute: 0);
    String type = 'IN_PERSON';
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 12),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 24),
                Text('Book New Appointment', style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                _buildFormInput(doctorController, 'Doctor Name', Icons.person_rounded),
                _buildFormInput(specialtyController, 'Specialty', Icons.medical_services_rounded),
                _buildFormInput(locationController, 'Location / Link', Icons.location_on_rounded),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildDateTimePicker(
                        'Date', 
                        DateFormat('MMM d').format(selectedDate), 
                        Icons.calendar_today_rounded,
                        () async {
                          final date = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
                          if (date != null) setModalState(() => selectedDate = date);
                        }
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDateTimePicker(
                        'Time', 
                        selectedTime.format(context), 
                        Icons.access_time_rounded,
                        () async {
                          final time = await showTimePicker(context: context, initialTime: selectedTime);
                          if (time != null) setModalState(() => selectedTime = time);
                        }
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text('Consultation Type', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _buildTypeChip('IN_PERSON', 'In Person', type == 'IN_PERSON', () => setModalState(() => type = 'IN_PERSON')),
                    const SizedBox(width: 12),
                    _buildTypeChip('VIRTUAL', 'Virtual', type == 'VIRTUAL', () => setModalState(() => type = 'VIRTUAL')),
                  ],
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: isSaving ? null : () async {
                      setModalState(() => isSaving = true);
                      
                      // Format time to HH:MM:SS for backend
                      final hour = selectedTime.hour.toString().padLeft(2, '0');
                      final minute = selectedTime.minute.toString().padLeft(2, '0');
                      final timeStr = '$hour:$minute:00';

                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      final navigator = Navigator.of(context);

                      final success = await Provider.of<ApiService>(context, listen: false).bookAppointment({
                        'patient_id': _patientId,
                        'doctor_name': doctorController.text,
                        'specialty': specialtyController.text,
                        'date': selectedDate.toIso8601String(),
                        'time': timeStr,
                        'type': type,
                        'location': locationController.text,
                        'status': 'Upcoming',
                      });

                      if (!mounted) return;
                      
                      if (success) {
                        navigator.pop();
                        _fetchData();
                        scaffoldMessenger.showSnackBar(const SnackBar(content: Text('Appointment successfully booked')));
                      } else {
                        setModalState(() => isSaving = false);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: isSaving 
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('SCHEDULE VISIT', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormInput(TextEditingController controller, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey[200]!)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey[200]!)),
          filled: true,
          fillColor: Colors.grey[50],
        ),
      ),
    );
  }

  Widget _buildDateTimePicker(String label, String value, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 10, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(icon, size: 16, color: Colors.blue),
                const SizedBox(width: 8),
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeChip(String value, String label, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? Colors.blue[50] : Colors.grey[50],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isSelected ? Colors.blue[200]! : Colors.grey[200]!),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.blue[700] : Colors.grey[600],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _rescheduleAppointment(Appointment a) async {
    DateTime selectedDate = a.date;
    TimeOfDay selectedTime = const TimeOfDay(hour: 9, minute: 0);
    try {
      final parts = a.time.split(':');
      selectedTime = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    } catch (_) {}

    final newDate = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
    if (newDate != null) {
      if (!mounted) return;
      final newTime = await showTimePicker(context: context, initialTime: selectedTime);
      if (newTime != null) {
        if (!mounted) return;
        final hour = newTime.hour.toString().padLeft(2, '0');
        final minute = newTime.minute.toString().padLeft(2, '0');
        final timeStr = '$hour:$minute:00';
        
        final scaffoldMessenger = ScaffoldMessenger.of(context);

        final success = await Provider.of<ApiService>(context, listen: false).updateAppointment(a.id, {
          'date': newDate.toIso8601String(),
          'time': timeStr,
          'status': 'Rescheduled',
        });
        if (success) {
          _fetchData();
          scaffoldMessenger.showSnackBar(const SnackBar(content: Text('Appointment successfully rescheduled')));
        }
      }
    }
  }

  Future<void> _joinConsultation(String? link) async {
    if (link == null || link.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Consultation link not available')));
      return;
    }
    final uri = Uri.parse(link);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open consultation link')));
    }
  }

  Future<void> _callEmergency() async {
    final uri = Uri.parse('tel:${_emergencyNumber.replaceAll('-', '')}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not start emergency call')));
    }
  }
}
