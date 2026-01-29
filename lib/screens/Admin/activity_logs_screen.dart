import 'package:flutter/material.dart';
import 'package:service_sphere/services/admin_services.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/widgets/admin/admin_bottom_nav_bar.dart';

class ActivityLogsScreen extends StatefulWidget {
  const ActivityLogsScreen({Key? key}) : super(key: key);

  @override
  _ActivityLogsScreenState createState() => _ActivityLogsScreenState();
}

class _ActivityLogsScreenState extends State<ActivityLogsScreen> {
  late Future<List<Map<String, dynamic>>> _logsFuture;
  String _selectedFilter = 'all'; // all, user_management, category_management, etc.

  @override
  void initState() {
    super.initState();
    _logsFuture = AdminServices.getAdminLogs();
  }

  List<Map<String, dynamic>> _filterLogs(
      List<Map<String, dynamic>> logs) {
    if (_selectedFilter == 'all') {
      return logs;
    }
    return logs
        .where((log) => (log['action'] ?? '').toString().contains(_selectedFilter))
        .toList();
  }

  Color _getActionColor(String action) {
    if (action.contains('delete') || action.contains('block')) {
      return Colors.red;
    } else if (action.contains('verify') || action.contains('add')) {
      return Colors.green;
    } else if (action.contains('edit') || action.contains('update')) {
      return Colors.blue;
    } else if (action.contains('view') || action.contains('list')) {
      return Colors.grey;
    }
    return Colors.amber;
  }

  IconData _getActionIcon(String action) {
    if (action.contains('delete')) {
      return Icons.delete_outline;
    } else if (action.contains('add')) {
      return Icons.add_circle_outline;
    } else if (action.contains('edit')) {
      return Icons.edit_outlined;
    } else if (action.contains('verify')) {
      return Icons.check_circle_outline;
    } else if (action.contains('block')) {
      return Icons.block_outlined;
    } else if (action.contains('view')) {
      return Icons.visibility_outlined;
    }
    return Icons.info_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Admin Activity Logs'),
        elevation: 2,
      ),
      body: Column(
        children: [
          // Filter Options
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _buildFilterChip('all', 'All Activities'),
                const SizedBox(width: 8),
                _buildFilterChip('user', 'User Management'),
                const SizedBox(width: 8),
                _buildFilterChip('category', 'Category Management'),
                const SizedBox(width: 8),
                _buildFilterChip('delete', 'Deletions'),
                const SizedBox(width: 8),
                _buildFilterChip('verify', 'Verifications'),
              ],
            ),
          ),

          // Logs List
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _logsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48),
                        const SizedBox(height: 16),
                        Text('Error: ${snapshot.error}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _logsFuture = AdminServices.getAdminLogs();
                            });
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                final allLogs = snapshot.data ?? [];
                final filteredLogs = _filterLogs(allLogs);

                if (filteredLogs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.history_outlined,
                          size: 48,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'No activity logs found',
                          style: TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: filteredLogs.length,
                  itemBuilder: (context, index) {
                    final log = filteredLogs[index];
                    final action = log['action'] ?? 'Unknown';
                    final timestamp = log['timestamp'] as dynamic;
                    final adminId = log['adminId'] ?? 'Unknown Admin';
                    final actionColor = _getActionColor(action);
                    final actionIcon = _getActionIcon(action);

                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: ListTile(
                        leading: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: actionColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            actionIcon,
                            color: actionColor,
                          ),
                        ),
                        title: Text(
                          action,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              'Admin: $adminId',
                              style: const TextStyle(fontSize: 12),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formatTimestamp(timestamp),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: Colors.grey,
                        ),
                        onTap: () {
                          _showLogDetails(context, log);
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: AdminBottomNavBar(
        currentRoute: '/admin-activity-logs',
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;

    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
      },
      backgroundColor: Colors.transparent,
      side: BorderSide(
        color: isSelected ? AppColors.primary : Colors.grey,
        width: isSelected ? 2 : 1,
      ),
    );
  }

  void _showLogDetails(BuildContext context, Map<String, dynamic> log) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Activity Details',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 16),
            _buildDetailRow('Action:', log['action'] ?? 'N/A'),
            const SizedBox(height: 12),
            _buildDetailRow('Admin ID:', log['adminId'] ?? 'N/A'),
            const SizedBox(height: 12),
            _buildDetailRow(
              'Timestamp:',
              _formatTimestamp(log['timestamp']),
            ),
            const SizedBox(height: 12),
            const Text(
              'Details:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                log['details'] ?? 'No additional details',
                style: const TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(height: 16),
            if (log['metadata'] != null) ...[
              const Text(
                'Additional Information:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  (log['metadata'] as Map).toString(),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
        ),
        Expanded(
          child: Text(value),
        ),
      ],
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';
    
    try {
      if (timestamp is DateTime) {
        return '${timestamp.day}/${timestamp.month}/${timestamp.year} ${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
      } else if (timestamp is String) {
        return timestamp;
      }
      return timestamp.toString();
    } catch (e) {
      return 'Invalid date';
    }
  }
}
