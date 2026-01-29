import 'package:flutter/material.dart';
import 'package:service_sphere/services/admin_services.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/widgets/admin/admin_bottom_nav_bar.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({Key? key}) : super(key: key);

  @override
  _ReportsScreenState createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _selectedFilter = 'all'; // all, pending, resolved
  late Future<List<Map<String, dynamic>>> _reportsFuture;

  @override
  void initState() {
    super.initState();
    _reportsFuture = AdminServices.getAllReports();
  }

  List<Map<String, dynamic>> _filterReports(
      List<Map<String, dynamic>> reports) {
    if (_selectedFilter == 'pending') {
      return reports.where((r) => r['status'] != 'resolved').toList();
    } else if (_selectedFilter == 'resolved') {
      return reports.where((r) => r['status'] == 'resolved').toList();
    }
    return reports;
  }

  Future<void> _resolveReport(String reportId) async {
    final notesController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Resolve Report'),
        content: TextField(
          controller: notesController,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Add resolution notes...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Resolve'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await AdminServices.resolveReport(
          reportId,
        );

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report resolved successfully')),
        );

        setState(() {
          _reportsFuture = AdminServices.getAllReports();
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    notesController.dispose();
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'resolved':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Reports Management'),
        elevation: 2,
      ),
      body: Column(
        children: [
          // Filter Tabs
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _buildFilterButton('all', 'All Reports'),
                const SizedBox(width: 8),
                _buildFilterButton('pending', 'Pending'),
                const SizedBox(width: 8),
                _buildFilterButton('resolved', 'Resolved'),
              ],
            ),
          ),

          // Reports List
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _reportsFuture,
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
                              _reportsFuture = AdminServices.getAllReports();
                            });
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                final allReports = snapshot.data ?? [];
                final filteredReports = _filterReports(allReports);

                if (filteredReports.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _selectedFilter == 'pending'
                              ? Icons.check_circle_outline
                              : Icons.inbox_outlined,
                          size: 48,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _selectedFilter == 'pending'
                              ? 'No pending reports'
                              : 'No reports found',
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: filteredReports.length,
                  itemBuilder: (context, index) {
                    final report = filteredReports[index];
                    final status = report['status'] ?? 'pending';

                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: ExpansionTile(
                        title: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    report['reportedUser'] ?? 'Unknown',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    report['reason'] ?? 'No reason provided',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _getStatusColor(status)
                                    .withOpacity(0.2),
                                border: Border.all(
                                  color: _getStatusColor(status),
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                status.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: _getStatusColor(status),
                                ),
                              ),
                            ),
                          ],
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildDetailRow(
                                  'Reported By:',
                                  report['reportedBy'] ?? 'Unknown',
                                ),
                                const SizedBox(height: 8),
                                _buildDetailRow(
                                  'Reason:',
                                  report['reason'] ?? 'Not provided',
                                ),
                                const SizedBox(height: 8),
                                _buildDetailRow(
                                  'Details:',
                                  report['details'] ?? 'Not provided',
                                ),
                                const SizedBox(height: 8),
                                _buildDetailRow(
                                  'Date:',
                                  report['reportedDate']?.toString() ?? 'Unknown',
                                ),
                                if (status == 'resolved') ...[
                                  const SizedBox(height: 8),
                                  _buildDetailRow(
                                    'Resolution Notes:',
                                    report['resolutionNotes'] ?? 'None',
                                  ),
                                ],
                                const SizedBox(height: 16),
                                if (status != 'resolved')
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          icon: const Icon(Icons.check),
                                          label: const Text('Resolve'),
                                          onPressed: () =>
                                              _resolveReport(report['id']),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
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
        currentRoute: '/admin-reports',
      ),
    );
  }

  Widget _buildFilterButton(String value, String label) {
    final isSelected = _selectedFilter == value;

    return Expanded(
      child: FilterChip(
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
}
