import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:service_sphere/services/admin_services.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/widgets/language_selector_widget.dart';
import 'package:service_sphere/widgets/admin/admin_bottom_nav_bar.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  _AdminDashboardState createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  late Future<Map<String, dynamic>> _statisticsFuture;

  @override
  void initState() {
    super.initState();
    _statisticsFuture = AdminServices.getDashboardStatistics();
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/welcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Prevent back button from going back
        return false;
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text('admin.dashboard'.tr()),
          elevation: 2,
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: LanguageToggleButton(showText: true),
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: _logout,
              tooltip: 'Logout',
            ),
          ],
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _statisticsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final stats = snapshot.data ?? {};

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Welcome Section
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary,
                          AppColors.primary.withOpacity(0.7),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.admin_panel_settings,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Welcome to Admin Panel',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Manage users, categories, and reports',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Statistics Cards
                  Text(
                    'Overview',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),

                  // Stats Grid
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: [
                      _buildStatCard(
                        icon: Icons.people,
                        title: 'Total Users',
                        value: '${stats['totalUsers'] ?? 0}',
                        color: Colors.blue,
                      ),
                      _buildStatCard(
                        icon: Icons.person_search,
                        title: 'Seekers',
                        value: '${stats['totalSeekers'] ?? 0}',
                        color: Colors.green,
                      ),
                      _buildStatCard(
                        icon: Icons.business,
                        title: 'Providers',
                        value: '${stats['totalProviders'] ?? 0}',
                        color: Colors.orange,
                      ),
                      _buildStatCard(
                        icon: Icons.verified_user,
                        title: 'Verified',
                        value: '${stats['verifiedProviders'] ?? 0}',
                        color: Colors.purple,
                      ),
                      _buildStatCard(
                        icon: Icons.calendar_today,
                        title: 'Total Bookings',
                        value: '${stats['totalBookings'] ?? 0}',
                        color: Colors.teal,
                      ),
                      _buildStatCard(
                        icon: Icons.check_circle,
                        title: 'Completed',
                        value: '${stats['completedBookings'] ?? 0}',
                        color: Colors.lightGreen,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Navigation Section
                  Text(
                    'Management',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),

                  // Menu Items
                  _buildMenuCard(
                    icon: Icons.people,
                    title: 'Users Management',
                    subtitle: 'View, block, and manage users',
                    onTap: () => Navigator.pushNamed(context, '/admin-users'),
                  ),
                  const SizedBox(height: 12),
                  _buildMenuCard(
                    icon: Icons.category,
                    title: 'Categories',
                    subtitle: 'Add, edit, and delete service categories',
                    onTap: () =>
                        Navigator.pushNamed(context, '/admin-categories'),
                  ),
                  const SizedBox(height: 12),
                  _buildMenuCard(
                    icon: Icons.report,
                    title: 'Reports',
                    subtitle: 'View and manage reported users',
                    onTap: () => Navigator.pushNamed(context, '/admin-reports'),
                  ),
                  const SizedBox(height: 12),
                  _buildMenuCard(
                    icon: Icons.verified_user,
                    title: 'Provider Verification',
                    subtitle: 'Review and verify providers',
                    onTap: () =>
                        Navigator.pushNamed(context, '/admin-verification'),
                  ),
                  const SizedBox(height: 12),
                  _buildMenuCard(
                    icon: Icons.history,
                    title: 'Activity Logs',
                    subtitle: 'View admin activity logs',
                    onTap: () => Navigator.pushNamed(context, '/admin-logs'),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        ),
        bottomNavigationBar: AdminBottomNavBar(
          currentRoute: '/admin-dashboard',
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primary),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}
