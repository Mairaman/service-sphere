import 'package:flutter/material.dart';
import 'package:service_sphere/services/admin_services.dart';
import 'package:service_sphere/models/user_model.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/widgets/admin/admin_bottom_nav_bar.dart';

class ProviderVerificationScreen extends StatefulWidget {
  const ProviderVerificationScreen({Key? key}) : super(key: key);

  @override
  _ProviderVerificationScreenState createState() =>
      _ProviderVerificationScreenState();
}

class _ProviderVerificationScreenState
    extends State<ProviderVerificationScreen> {
  late Future<List<UserModel>> _unverifiedProvidersFuture;

  @override
  void initState() {
    super.initState();
    _unverifiedProvidersFuture =
        AdminServices.getUnverifiedProviders();
  }

  Future<void> _verifyProvider(UserModel provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Verify Provider'),
        content: const Text(
          'Are you sure you want to verify this provider? '
          'They will be able to accept bookings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Verify'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await AdminServices.verifyUser(provider.id, true);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Provider verified successfully')),
        );

        setState(() {
          _unverifiedProvidersFuture =
              AdminServices.getUnverifiedProviders();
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
  }

  Future<void> _rejectProvider(UserModel provider) async {
    final reasonController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Provider'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Are you sure you want to reject this provider?',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Reason for rejection (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await AdminServices.deleteUser(provider.id);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Provider rejected')),
        );

        setState(() {
          _unverifiedProvidersFuture =
              AdminServices.getUnverifiedProviders();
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

    reasonController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Provider Verification'),
        elevation: 2,
      ),
      body: FutureBuilder<List<UserModel>>(
        future: _unverifiedProvidersFuture,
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
                        _unverifiedProvidersFuture =
                            AdminServices.getUnverifiedProviders();
                      });
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final providers = snapshot.data ?? [];

          if (providers.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 48,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'All providers are verified',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: providers.length,
            itemBuilder: (context, index) {
              final provider = providers[index];

              return Card(
                margin: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                child: ExpansionTile(
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.fullName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        provider.email,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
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
                            'Email:',
                            provider.email,
                          ),
                          const SizedBox(height: 8),
                          _buildDetailRow(
                            'Phone:',
                            provider.phone,
                          ),
                          const SizedBox(height: 8),
                          _buildDetailRow(
                            'Category:',
                            (provider.services?.isNotEmpty ?? false)
                                ? provider.services!.join(', ')
                                : 'Not provided',
                          ),
                          const SizedBox(height: 8),
                          _buildDetailRow(
                            'Address:',
                            provider.address ?? 'Not provided',
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Services Offered:',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall,
                          ),
                          const SizedBox(height: 8),
                          FutureBuilder<List<Map<String, dynamic>>>(
                            future: AdminServices.getProviderServices(
                                provider.id),
                            builder: (context, serviceSnapshot) {
                              if (serviceSnapshot.hasData) {
                                final services = serviceSnapshot.data ?? [];
                                return services.isEmpty
                                    ? const Text('No services listed')
                                    : Column(
                                        children: services
                                            .map(
                                              (service) =>
                                                  Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        vertical: 4),
                                                    child: Row(
                                                      children: [
                                                        const Icon(
                                                          Icons
                                                              .check_circle_outline,
                                                          size: 16,
                                                          color: Colors
                                                              .green,
                                                        ),
                                                        const SizedBox(
                                                            width: 8),
                                                        Expanded(
                                                          child: Text(
                                                            service['name'] ??
                                                                'Unknown',
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                            )
                                            .toList(),
                                      );
                              }
                              return const SizedBox(
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  icon: const Icon(Icons.check),
                                  label: const Text('Verify'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                  ),
                                  onPressed: () =>
                                      _verifyProvider(provider),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  icon: const Icon(Icons.close),
                                  label: const Text('Reject'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                  ),
                                  onPressed: () =>
                                      _rejectProvider(provider),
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
      bottomNavigationBar: AdminBottomNavBar(
        currentRoute: '/admin-provider-verification',
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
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
