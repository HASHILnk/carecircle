import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/notification_provider.dart';
import '../models/notification_model.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => _confirmClearAll(context),
            tooltip: 'Clear All',
          ),
        ],
      ),
      body: Consumer<NotificationProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.notifications.isEmpty && provider.aiRisks.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (provider.notifications.isEmpty && provider.aiRisks.isEmpty) {
            return _buildEmptyState(context);
          }

          return RefreshIndicator(
            onRefresh: () async {
              await provider.fetchNotifications();
              await provider.fetchAiRisks();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (provider.aiRisks.isNotEmpty) ...[
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome, size: 20, color: Colors.blue),
                      const SizedBox(width: 8),
                      Text(
                        'AI HEALTH RISKS',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...provider.aiRisks.map((risk) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildNotificationCard(context, risk, provider, isAi: true),
                  )),
                  const Divider(height: 32),
                ],
                if (provider.notifications.isNotEmpty) ...[
                  Text(
                    'RECENT ALERTS',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...provider.notifications.map((notification) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildNotificationCard(context, notification, provider),
                  )),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'No notifications available',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 8),
          const Text('You\'re all caught up!', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(BuildContext context, NotificationModel alert, NotificationProvider provider, {bool isAi = false}) {
    final severityColor = isAi ? _getAiSeverityColor(alert.type) : _getSeverityColor(alert.type);
    final bool isRead = isAi ? false : alert.isRead;

    return Card(
      elevation: 0,
      color: isRead ? Colors.grey.shade50 : severityColor.withOpacity(0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isRead ? Colors.grey.shade200 : severityColor.withOpacity(0.2),
          width: isAi ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: () => isAi ? _showAiRiskDetails(context, alert, provider) : _showNotificationDetails(context, alert, provider),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isRead ? Colors.grey.shade200 : severityColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isAi ? _getAiIconForType(alert.type) : _getIconForType(alert.type),
                  color: isRead ? Colors.grey : severityColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            isAi ? alert.title.replaceAll('_', ' ') : alert.title,
                            style: TextStyle(
                              fontWeight: isRead ? FontWeight.w500 : FontWeight.bold,
                              fontSize: 16,
                              color: isRead ? Colors.grey.shade700 : Colors.black87,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isAi)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.blue.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.auto_awesome, size: 10, color: Colors.blue),
                                SizedBox(width: 4),
                                Text('AI', style: TextStyle(color: Colors.blue, fontSize: 10, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )
                        else if (!alert.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: severityColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alert.message,
                      style: TextStyle(
                        color: isRead ? Colors.grey : Colors.black54,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 14, color: Colors.grey.shade400),
                        const SizedBox(width: 4),
                        Text(
                          _formatTimestamp(alert.timestamp),
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                        ),
                        const Spacer(),
                        if (isAi)
                          TextButton(
                            onPressed: () => provider.resolveAiRisk(alert.id),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(50, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Resolve', style: TextStyle(fontSize: 12, color: Colors.green)),
                          )
                        else if (!alert.isRead)
                          TextButton(
                            onPressed: () => provider.markAsRead(alert.id),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(50, 30),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Mark as Read', style: TextStyle(fontSize: 12)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getSeverityColor(String type) {
    switch (type) {
      case 'FALL_ALERT':
      case 'FALL_DETECTED':
      case 'EMERGENCY_ALERT':
        return Colors.red;
      case 'GEOFENCE_EXIT':
      case 'LOW_BATTERY':
      case 'DEVICE_DISCONNECTED':
        return Colors.orange;
      case 'MEDICATION_REMINDER':
        return Colors.blue;
      default:
        return Colors.blue;
    }
  }

  Color _getAiSeverityColor(String type) {
    switch (type) {
      case 'HIGH_HEART_RATE':
      case 'LOW_OXYGEN':
        return Colors.red;
      case 'LOW_HEART_RATE':
      case 'HIGH_FALL_RISK':
        return Colors.orange;
      case 'FEVER_DETECTED':
        return Colors.yellow.shade800;
      case 'LOW_ACTIVITY':
        return Colors.blue;
      default:
        return Colors.blue;
    }
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'FALL_ALERT':
      case 'FALL_DETECTED':
        return Icons.warning_amber_rounded;
      case 'GEOFENCE_EXIT':
        return Icons.location_off_outlined;
      case 'LOW_BATTERY':
        return Icons.battery_alert_outlined;
      case 'MEDICATION_REMINDER':
        return Icons.medication_outlined;
      case 'DEVICE_DISCONNECTED':
        return Icons.watch_off_outlined;
      case 'EMERGENCY_ALERT':
        return Icons.sos;
      default:
        return Icons.notifications_active_outlined;
    }
  }

  IconData _getAiIconForType(String type) {
    switch (type) {
      case 'HIGH_HEART_RATE':
      case 'LOW_HEART_RATE':
        return Icons.favorite_rounded;
      case 'FEVER_DETECTED':
        return Icons.thermostat_rounded;
      case 'LOW_OXYGEN':
        return Icons.air_rounded;
      case 'HIGH_FALL_RISK':
        return Icons.accessible_forward_rounded;
      case 'LOW_ACTIVITY':
        return Icons.directions_walk_rounded;
      default:
        return Icons.auto_awesome;
    }
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final difference = now.difference(dt);
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    return DateFormat('MMM d, HH:mm').format(dt);
  }

  void _showNotificationDetails(BuildContext context, NotificationModel alert, NotificationProvider provider) {
    if (!alert.isRead) provider.markAsRead(alert.id);
    
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_getIconForType(alert.type), color: _getSeverityColor(alert.type), size: 32),
                const SizedBox(width: 16),
                Text(alert.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
              ],
            ),
            const SizedBox(height: 20),
            Text(alert.message, style: const TextStyle(fontSize: 16, height: 1.5)),
            const SizedBox(height: 12),
            Text(
              'Occurred at: ${DateFormat('MMMM d, h:mm a').format(alert.timestamp)}',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/location'),
                    icon: const Icon(Icons.map),
                    label: const Text('View Location'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/emergency'),
                    icon: const Icon(Icons.phone),
                    label: const Text('Call Emergency'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showAiRiskDetails(BuildContext context, NotificationModel risk, NotificationProvider provider) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(_getAiIconForType(risk.type), color: _getAiSeverityColor(risk.type), size: 32),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(risk.title.replaceAll('_', ' '), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      const Text('AI Health Analysis', style: TextStyle(color: Colors.blue, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.05),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.blue.withOpacity(0.1)),
              ),
              child: Text(
                risk.message,
                style: const TextStyle(fontSize: 16, height: 1.5, fontStyle: FontStyle.italic),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Detected at: ${DateFormat('MMMM d, h:mm a').format(risk.timestamp)}',
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final success = await provider.resolveAiRisk(risk.id);
                  if (success && context.mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Resolve Risk Event'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _confirmClearAll(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Notifications?'),
        content: const Text('This will remove all alerts for this patient.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await Provider.of<NotificationProvider>(context, listen: false).clearAll();
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Clear All', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
