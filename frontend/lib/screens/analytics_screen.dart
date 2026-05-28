import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/analytics_model.dart';
import '../services/api_service.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedRange = 'Week';
  bool _isLoading = true;
  String? _errorMessage;
  final int _patientId = 1;

  HeartRateAnalytics? _hrAnalytics;
  TemperatureAnalytics? _tempAnalytics;
  ActivityAnalytics? _activityAnalytics;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_handleTabChange);
    _fetchData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabChange() {
    if (_tabController.indexIsChanging) return;
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final range = _selectedRange.toLowerCase();

      if (_tabController.index == 0) {
        _hrAnalytics = await apiService.getHeartRateAnalytics(_patientId, range);
      } else if (_tabController.index == 1) {
        _tempAnalytics = await apiService.getTemperatureAnalytics(_patientId, range);
      } else {
        _activityAnalytics = await apiService.getActivityAnalytics(_patientId, range);
      }

      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to load analytics data';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Health Analytics', style: TextStyle(fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Heart Rate'),
            Tab(text: 'Temp'),
            Tab(text: 'Activity'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildRangeSelector(),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(child: Text(_errorMessage!))
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildHeartRateTab(),
                          _buildTemperatureTab(),
                          _buildActivityTab(),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildRangeSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: ['Today', 'Week', 'Month'].map((range) {
          final isSelected = _selectedRange == range;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: ChoiceChip(
              label: Text(range),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() => _selectedRange = range);
                  _fetchData();
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildHeartRateTab() {
    if (_hrAnalytics == null) return const SizedBox.shrink();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          _buildStatsRow([
            _buildStatCard('Average', '${_hrAnalytics!.average.toInt()} BPM', Icons.favorite, Colors.red),
            _buildStatCard('Max', '${_hrAnalytics!.maximum.toInt()} BPM', Icons.trending_up, Colors.redAccent),
            _buildStatCard('Min', '${_hrAnalytics!.minimum.toInt()} BPM', Icons.trending_down, Colors.orange),
          ]),
          const SizedBox(height: 24),
          _buildChartContainer('Weekly Trend', _buildLineChart(_hrAnalytics!.trend)),
        ],
      ),
    );
  }

  Widget _buildTemperatureTab() {
    if (_tempAnalytics == null) return const SizedBox.shrink();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          _buildStatsRow([
            _buildStatCard('Current', '${_tempAnalytics!.current.toStringAsFixed(1)}°C', Icons.thermostat, Colors.orange),
            _buildStatCard('Highest', '${_tempAnalytics!.highest.toStringAsFixed(1)}°C', Icons.arrow_upward, Colors.red),
            _buildStatCard('Lowest', '${_tempAnalytics!.lowest.toStringAsFixed(1)}°C', Icons.arrow_downward, Colors.blue),
          ]),
          const SizedBox(height: 24),
          _buildChartContainer('Temperature Trend', _buildBarChart(_tempAnalytics!.trend)),
        ],
      ),
    );
  }

  Widget _buildActivityTab() {
    if (_activityAnalytics == null) return const SizedBox.shrink();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          _buildStatsRow([
            _buildStatCard('Steps', '${_activityAnalytics!.totalSteps}', Icons.directions_walk, Colors.blue),
            _buildStatCard('Active', '${_activityAnalytics!.activeMinutes}m', Icons.timer, Colors.green),
            _buildStatCard('Calories', '${_activityAnalytics!.caloriesBurned}', Icons.local_fire_department, Colors.orange),
          ]),
          const SizedBox(height: 24),
          _buildChartContainer('Activity Distribution', _buildPieChart(_activityAnalytics!.distribution)),
        ],
      ),
    );
  }

  Widget _buildStatsRow(List<Widget> children) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: children.map((e) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: e))).toList(),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 0,
      color: color.withOpacity(0.05),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: color.withOpacity(0.1))),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildChartContainer(String title, Widget chart) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 24),
            SizedBox(height: 250, child: chart),
          ],
        ),
      ),
    );
  }

  Widget _buildLineChart(List<ChartPoint> data) {
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: _buildTitlesData(data),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: data.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.value)).toList(),
            isCurved: true,
            color: Colors.red,
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(show: true, color: Colors.red.withOpacity(0.1)),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<ChartPoint> data) {
    return BarChart(
      BarChartData(
        gridData: const FlGridData(show: false),
        titlesData: _buildTitlesData(data),
        borderData: FlBorderData(show: false),
        barGroups: data.asMap().entries.map((e) => BarChartGroupData(x: e.key, barRods: [BarChartRodData(toY: e.value.value, color: Colors.orange, width: 16, borderRadius: BorderRadius.circular(4))])).toList(),
      ),
    );
  }

  Widget _buildPieChart(Map<String, double> distribution) {
    final colors = [Colors.blue, Colors.green, Colors.orange, Colors.purple];
    int colorIndex = 0;

    return PieChart(
      PieChartData(
        sectionsSpace: 4,
        centerSpaceRadius: 40,
        sections: distribution.entries.map((e) {
          final color = colors[colorIndex % colors.length];
          colorIndex++;
          return PieChartSectionData(
            color: color,
            value: e.value,
            title: '${e.value.toInt()}%',
            radius: 50,
            titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
            badgeWidget: _buildPieBadge(e.key, color),
            badgePositionPercentageOffset: 1.3,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPieBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)]),
      child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
    );
  }

  FlTitlesData _buildTitlesData(List<ChartPoint> data) {
    return FlTitlesData(
      show: true,
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          getTitlesWidget: (value, meta) {
            final index = value.toInt();
            if (index >= 0 && index < data.length) {
              return Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(data[index].label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}
