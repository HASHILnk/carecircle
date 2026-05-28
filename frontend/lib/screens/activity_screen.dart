import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/activity_model.dart';
import '../services/api_service.dart';
import '../services/activity_provider.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final int _patientId = 1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ActivityProvider>(context, listen: false).fetchActivityHistory();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activityProvider = Provider.of<ActivityProvider>(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: RefreshIndicator(
        onRefresh: () => activityProvider.fetchActivityHistory(),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            _buildSliverHeader(theme, activityProvider),
            SliverToBoxAdapter(
              child: activityProvider.isLoading 
                ? const SizedBox(height: 400, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
                : activityProvider.error != null
                  ? SizedBox(height: 400, child: Center(child: Text(activityProvider.error!, style: const TextStyle(color: Colors.red))))
                  : _buildContent(theme, activityProvider),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliverHeader(ThemeData theme, ActivityProvider provider) {
    final summary = provider.activityHistory?.summary;
    final stepProgress = provider.stepProgress;
    final waterProgress = provider.waterProgress;

    return SliverAppBar(
      expandedHeight: 340,
      pinned: true,
      stretch: true,
      elevation: 0,
      backgroundColor: theme.colorScheme.primary,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [theme.colorScheme.primary, theme.colorScheme.primary.withBlue(180)],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 160,
                      height: 160,
                      child: CircularProgressIndicator(
                        value: stepProgress.clamp(0.0, 1.0),
                        strokeWidth: 10,
                        backgroundColor: Colors.white.withOpacity(0.1),
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    SizedBox(
                      width: 130,
                      height: 130,
                      child: CircularProgressIndicator(
                        value: waterProgress.clamp(0.0, 1.0),
                        strokeWidth: 10,
                        backgroundColor: Colors.white.withOpacity(0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.blueAccent.shade100),
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Column(
                      children: [
                        const Icon(Icons.directions_run_rounded, color: Colors.white, size: 20),
                        Text(
                          '${summary?.totalSteps ?? 0}',
                          style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                        ),
                        const Text(
                          'STEPS TODAY',
                          style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildHeaderStat('Exercise', '${summary?.totalExerciseMinutes ?? 0}m', Icons.timer_rounded),
                      _buildHeaderStat('Hydration', '${summary?.totalWater ?? 0}ml', Icons.water_drop_rounded),
                      _buildHeaderStat('Sleep', summary?.lastSleepDuration ?? '0h', Icons.bedtime_rounded),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      title: const Text('Activity Management', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildHeaderStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 16),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildContent(ThemeData theme, ActivityProvider provider) {
    return Column(
      children: [
        const SizedBox(height: 24),
        Container(
          height: 50,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(25),
          ),
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey,
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            indicator: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(25),
            ),
            tabs: const [
              Tab(text: 'Workout'),
              Tab(text: 'Water'),
              Tab(text: 'Sleep'),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 600, // Fixed height for TabBarView in Sliver
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildExerciseTab(theme, provider),
              _buildWaterTab(theme, provider),
              _buildSleepTab(theme, provider),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExerciseTab(ThemeData theme, ActivityProvider provider) {
    final exercises = provider.activityHistory?.exercises ?? [];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Workouts', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              IconButton.filledTonal(onPressed: () => _showAddExerciseForm(provider), icon: const Icon(Icons.add, size: 20)),
            ],
          ),
          const SizedBox(height: 16),
          if (exercises.isEmpty) _buildEmptyState('No workouts recorded today')
          else Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: exercises.length,
              itemBuilder: (context, index) {
                final ex = exercises[index];
                return _buildListItem(
                  theme,
                  ex.name,
                  '${ex.type} • ${ex.duration}m • ${ex.calories}kcal',
                  DateFormat('h:mm a').format(ex.timestamp),
                  Icons.fitness_center_rounded,
                  _getIntensityColor(ex.intensity),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWaterTab(ThemeData theme, ActivityProvider provider) {
    final waters = provider.activityHistory?.waterIntake ?? [];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildQuickDrink(theme, provider, 'Glass', 250, Icons.local_drink_rounded, Colors.blue),
              _buildQuickDrink(theme, provider, 'Bottle', 500, Icons.wine_bar_rounded, Colors.cyan),
              _buildQuickDrink(theme, provider, 'Tea', 150, Icons.emoji_food_beverage_rounded, Colors.brown),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Hydration History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              IconButton.filledTonal(onPressed: () => _showAddWaterForm(provider), icon: const Icon(Icons.add, size: 20)),
            ],
          ),
          const SizedBox(height: 16),
          if (waters.isEmpty) _buildEmptyState('No water intake recorded')
          else Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: waters.length,
              itemBuilder: (context, index) {
                final w = waters[index];
                return _buildListItem(theme, w.type, '${w.quantity} ml', DateFormat('h:mm a').format(w.timestamp), Icons.water_drop_rounded, Colors.blue);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSleepTab(ThemeData theme, ActivityProvider provider) {
    final sleeps = provider.activityHistory?.sleepRecords ?? [];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Sleep Records', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              IconButton.filledTonal(onPressed: () => _showAddSleepForm(provider), icon: const Icon(Icons.add, size: 20)),
            ],
          ),
          const SizedBox(height: 16),
          if (sleeps.isEmpty) _buildEmptyState('No sleep data for today')
          else Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: sleeps.length,
              itemBuilder: (context, index) {
                final s = sleeps[index];
                final duration = s.wakeUp.difference(s.bedtime);
                return _buildListItem(
                  theme,
                  '${duration.inHours}h ${duration.inMinutes.remainder(60)}m',
                  'Quality: ${s.quality} • Bedtime: ${DateFormat('h:mm a').format(s.bedtime)}',
                  DateFormat('MMM d').format(s.wakeUp),
                  Icons.bedtime_rounded,
                  Colors.indigo,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListItem(ThemeData theme, String title, String sub, String time, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade50),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        subtitle: Text(sub, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
        trailing: Text(time, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey.shade400)),
      ),
    );
  }

  Widget _buildEmptyState(String msg) {
    return Padding(
      padding: const EdgeInsets.all(40.0),
      child: Column(
        children: [
          Icon(Icons.query_stats_rounded, color: Colors.grey.shade200, size: 48),
          const SizedBox(height: 12),
          Text(msg, style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildQuickDrink(ThemeData theme, ActivityProvider provider, String title, int ml, IconData icon, Color color) {
    return InkWell(
      onTap: () => provider.addWater(title, ml),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text('$ml ml', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            Text(title, style: TextStyle(color: color.withOpacity(0.6), fontSize: 9, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Color _getIntensityColor(String intensity) {
    switch (intensity.toLowerCase()) {
      case 'low': return Colors.green;
      case 'high': return Colors.red;
      default: return Colors.orange;
    }
  }

  // --- ACTIONS & FORMS (Preserved & Adjusted) ---

  void _showAddExerciseForm(ActivityProvider provider) {
    final name = TextEditingController();
    final type = TextEditingController();
    final dur = TextEditingController();
    final kcal = TextEditingController();
    String inty = 'Medium';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('New Exercise', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            TextField(controller: name, decoration: _inputStyle('Name (e.g. Morning Walk)')),
            const SizedBox(height: 16),
            TextField(controller: type, decoration: _inputStyle('Type (e.g. Cardio)')),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: TextField(controller: dur, decoration: _inputStyle('Dur (m)'), keyboardType: TextInputType.number)),
                const SizedBox(width: 16),
                Expanded(child: TextField(controller: kcal, decoration: _inputStyle('Kcal'), keyboardType: TextInputType.number)),
              ],
            ),
            const SizedBox(height: 32),
            SizedBox(width: double.infinity, height: 55, child: ElevatedButton(
              onPressed: () { provider.addExercise(name.text, type.text, int.tryParse(dur.text) ?? 0, int.tryParse(kcal.text) ?? 0, inty); Navigator.pop(context); },
              style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: const Text('Save Workout', style: TextStyle(fontWeight: FontWeight.bold)),
            )),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputStyle(String label) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: Colors.grey.shade50,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    labelStyle: const TextStyle(fontSize: 14),
  );

  void _showAddWaterForm(ActivityProvider provider) {
    final type = TextEditingController(text: 'Water');
    final qty = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Hydration Info', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            TextField(controller: type, decoration: _inputStyle('Drink Type')),
            const SizedBox(height: 16),
            TextField(controller: qty, decoration: _inputStyle('Quantity (ml)'), keyboardType: TextInputType.number),
            const SizedBox(height: 32),
            SizedBox(width: double.infinity, height: 55, child: ElevatedButton(
              onPressed: () { provider.addWater(type.text, int.tryParse(qty.text) ?? 0); Navigator.pop(context); },
              style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: const Text('Add Intake', style: TextStyle(fontWeight: FontWeight.bold)),
            )),
          ],
        ),
      ),
    );
  }

  void _showAddSleepForm(ActivityProvider provider) async {
    // Simplified trigger for logic preservation
    final dt = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (dt != null) {
      provider.addSleep(DateTime.now().subtract(const Duration(hours: 8)), DateTime.now(), 'Good');
    }
  }
}
