import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:service_sphere/models/booking_model.dart';
import 'package:service_sphere/models/service_model.dart';
import 'package:service_sphere/providers/booking_provider.dart';
import 'package:service_sphere/providers/provider_provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/screens/provider/provider_ai_chatbot_screen.dart';
import 'package:service_sphere/screens/provider/add_service_screen.dart';
import 'package:service_sphere/screens/provider/earnings_screen.dart';
import 'package:service_sphere/screens/provider/provider_profile_screen.dart';
import 'package:service_sphere/screens/provider/job_management_screen.dart';
import 'package:service_sphere/screens/provider/service_management_screen.dart';
import 'package:service_sphere/screens/provider/provider_schedule_screen.dart';
import 'package:service_sphere/screens/shared/chat_list_screen.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/widgets/language_selector_widget.dart';
import 'package:service_sphere/widgets/provider/stat_card.dart';
import 'package:service_sphere/widgets/provider/quick_action_card.dart';
import 'package:service_sphere/widgets/provider/availability_switch.dart';

class ProviderDashboard extends StatefulWidget {
  const ProviderDashboard({Key? key}) : super(key: key);

  @override
  _ProviderDashboardState createState() => _ProviderDashboardState();
}

class _ProviderDashboardState extends State<ProviderDashboard> {
  int _currentTab = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDashboardData();
    });
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final bookingProvider = Provider.of<BookingProvider>(context, listen: false);
    final providerProvider = Provider.of<ProviderProvider>(context, listen: false);
    
    if (userProvider.currentUser != null) {
      final userId = userProvider.currentUser!.id;
      
      await Future.wait([
        bookingProvider.loadStats(userId, 'provider'),
        bookingProvider.loadUserBookings(isProvider: true),
        providerProvider.loadServices(userId),
      ]);
    }
    
    setState(() => _isLoading = false);
  }

  Widget _buildDashboardTab(UserProvider userProvider, BookingProvider bookingProvider, ProviderProvider providerProvider) {
    final stats = _getDashboardStats(bookingProvider);
    final recentBookings = _getRecentBookings(bookingProvider);
    final recentServices = _getRecentServices(providerProvider);

    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Header with Stats
            _buildWelcomeHeader(userProvider, stats),
            SizedBox(height: 20),

            // Quick Stats Grid
            _buildStatsGrid(stats),
            SizedBox(height: 20),

            // Availability Switch
            AvailabilitySwitch(
              initialValue: userProvider.currentUser?.isAvailable ?? true,
              onChanged: (value) {
                _updateAvailability(value);
              },
            ),
            SizedBox(height: 20),

            // Quick Actions Grid
            _buildQuickActionsGrid(),
            SizedBox(height: 20),

            // Recent Bookings Section
            _buildRecentBookingsSection(recentBookings),
            SizedBox(height: 20),

            // My Services Section
            _buildMyServicesSection(recentServices, providerProvider),
            SizedBox(height: 20),

            // Performance Metrics
            _buildPerformanceMetrics(bookingProvider, userProvider),
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeHeader(UserProvider userProvider, Map<String, dynamic> stats) {
    final user = userProvider.currentUser;
    
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundImage: user?.profilePicture != null
                      ? NetworkImage(user!.profilePicture!)
                      : null,
                  backgroundColor: AppColors.primary.withOpacity(0.1),
                  child: user?.profilePicture == null
                      ? Icon(Icons.person, color: AppColors.primary, size: 30)
                      : null,
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'home.welcome_back'.tr(),
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.secondary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        user?.fullName ?? 'Provider',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onBackground,
                        ),
                      ),
                      SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: user?.isAvailable ?? false
                                  ? Colors.green.withOpacity(0.1)
                                  : Colors.red.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: user?.isAvailable ?? false ? Colors.green : Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  user?.isAvailable ?? false ? 'provider.dashboard.online'.tr() : 'provider.dashboard.offline'.tr(),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: user?.isAvailable ?? false ? Colors.green : Colors.red,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                const LanguageToggleButton(showText: true),
              ],
            ),
            SizedBox(height: 16),
            Divider(),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildMiniStat(
                  'provider.dashboard.todays_earnings'.tr(),
                  'Rs ${stats['todayEarnings']}',
                  Icons.attach_money,
                  Colors.green,
                ),
                _buildMiniStat(
                  'provider.dashboard.response_rate'.tr(),
                  '95%',
                  Icons.timer,
                  Colors.blue,
                ),
                _buildMiniStat(
                  'provider.dashboard.rating'.tr(),
                  '${user?.rating ?? 0.0}',
                  Icons.star,
                  Colors.amber,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniStat(String title, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.onBackground,
          ),
        ),
        SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 10,
            color: AppColors.secondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsGrid(Map<String, dynamic> stats) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.2,
      children: [
        StatCard(
          title: 'provider.dashboard.pending_jobs'.tr(),
          value: stats['pendingRequests'].toString(),
          icon: Icons.pending_actions,
          color: AppColors.pending,
          onTap: () {
            setState(() => _currentTab = 1);
          },
        ),
        StatCard(
          title: 'provider.dashboard.active_jobs'.tr(),
          value: stats['activeJobs'].toString(),
          icon: Icons.work,
          color: AppColors.confirmed,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ServiceManagementScreen(),
              ),
            );
          },
        ),
        StatCard(
          title: 'provider.dashboard.total_earnings'.tr(),
          value: 'Rs ${stats['totalEarnings']}',
          icon: Icons.attach_money,
          color: AppColors.success,
          onTap: () {
            setState(() => _currentTab = 2);
          },
        ),
        StatCard(
          title: 'provider.dashboard.completed_jobs'.tr(),
          value: stats['completedJobs'].toString(),
          icon: Icons.check_circle,
          color: Colors.green,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ServiceManagementScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildQuickActionsGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'provider.dashboard.quick_actions'.tr(),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.onBackground,
          ),
        ),
        SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 0.9,
          children: [
            QuickActionCard(
              title: 'provider.dashboard.add_service'.tr(),
              icon: Icons.add,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddServiceScreen(),
                  ),
                );
              },
              backgroundColor: Colors.blue.withOpacity(0.1),
              iconColor: Colors.blue,
            ),
            QuickActionCard(
              title: 'provider.dashboard.ai_assistant'.tr(),
              icon: Icons.smart_toy,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProviderAIChatbotScreen(),
                  ),
                );
              },
              backgroundColor: Colors.purple.withOpacity(0.1),
              iconColor: Colors.purple,
            ),
            QuickActionCard(
              title: 'provider.dashboard.chat'.tr(),
              icon: Icons.chat,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ChatListScreen(isProviderView: true),
                  ),
                );
              },
              backgroundColor: Colors.green.withOpacity(0.1),
              iconColor: Colors.green,
            ),
            QuickActionCard(
              title: 'provider.dashboard.earnings'.tr(),
              icon: Icons.bar_chart,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EarningsScreen(),
                  ),
                );
              },
              backgroundColor: Colors.orange.withOpacity(0.1),
              iconColor: Colors.orange,
            ),
          ],
        ),
        SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 0.9,
          children: [
            QuickActionCard(
              title: 'provider.dashboard.profile'.tr(),
              icon: Icons.person,
              onTap: () {
                setState(() => _currentTab = 3);
              },
              backgroundColor: Colors.red.withOpacity(0.1),
              iconColor: Colors.red,
            ),
            QuickActionCard(
              title: 'provider.dashboard.services'.tr(),
              icon: Icons.work,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ServiceManagementScreen(),
                  ),
                );
              },
              backgroundColor: Colors.indigo.withOpacity(0.1),
              iconColor: Colors.indigo,
            ),
            QuickActionCard(
              title: 'provider.dashboard.schedule'.tr(),
              icon: Icons.calendar_today,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProviderScheduleScreen(),
                  ),
                );
              },
              backgroundColor: Colors.teal.withOpacity(0.1),
              iconColor: Colors.teal,
            ),
            QuickActionCard(
              title: 'provider.dashboard.help'.tr(),
              icon: Icons.help,
              onTap: () {
                // Navigate to help screen
                _showComingSoon('Help Center');
              },
              backgroundColor: Colors.brown.withOpacity(0.1),
              iconColor: Colors.brown,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecentBookingsSection(List<BookingModel> bookings) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'provider.dashboard.recent_bookings'.tr(),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            TextButton(
              onPressed: () {
                setState(() => _currentTab = 1);
              },
              child: Text('provider.dashboard.view_all'.tr()),
            ),
          ],
        ),
        SizedBox(height: 12),
        if (bookings.isEmpty)
          _buildEmptyState(
            icon: Icons.list,
            title: 'provider.dashboard.no_bookings_yet'.tr(),
            subtitle: 'provider.dashboard.new_job_requests'.tr(),
          )
        else
          Card(
            elevation: 2,
            child: Column(
              children: bookings.map((booking) => _buildBookingItem(booking)).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildBookingItem(BookingModel booking) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: _getStatusColor(booking.status).withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          _getStatusIcon(booking.status),
          color: _getStatusColor(booking.status),
          size: 20,
        ),
      ),
      title: Text(
        booking.serviceType,
        style: TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        '${booking.seekerName} • ${booking.formattedDate}',
        style: TextStyle(fontSize: 12),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'Rs ${booking.totalAmount}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          SizedBox(height: 4),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _getStatusColor(booking.status).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              booking.status,
              style: TextStyle(
                fontSize: 10,
                color: _getStatusColor(booking.status),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      onTap: () {
        _showBookingDetails(booking);
      },
    );
  }

  Widget _buildMyServicesSection(List<ServiceModel> services, ProviderProvider providerProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'provider.my_services'.tr(),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ServiceManagementScreen(),
                  ),
                );
              },
              child: Text('common.manage'.tr()),
            ),
          ],
        ),
        SizedBox(height: 12),
        if (services.isEmpty)
          _buildEmptyState(
            icon: Icons.work_outline,
            title: 'provider.no_services'.tr(),
            subtitle: 'provider.add_first_service'.tr(),
            actionText: 'provider.add_service'.tr(),
            onAction: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddServiceScreen(),
                ),
              );
            },
          )
        else
          Card(
            elevation: 2,
            child: Column(
              children: services.map((service) => _buildServiceItem(service)).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildServiceItem(ServiceModel service) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: service.isActive
              ? AppColors.primary.withOpacity(0.1)
              : Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          Icons.work,
          color: service.isActive ? AppColors.primary : Colors.grey,
          size: 20,
        ),
      ),
      title: Text(
        service.title,
        style: TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(service.category),
          SizedBox(height: 4),
          Text(
            service.formattedPrice,
            style: TextStyle(fontSize: 12, color: AppColors.primary),
          ),
        ],
      ),
      trailing: Switch(
        value: service.isActive,
        onChanged: (value) {
          _toggleServiceStatus(service, value);
        },
        activeColor: AppColors.primary,
      ),
      onTap: () {
        // Navigate to service details
        _showServiceDetails(service);
      },
    );
  }

  Widget _buildPerformanceMetrics(BookingProvider bookingProvider, UserProvider userProvider) {
    final user = userProvider.currentUser;

    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'provider.dashboard.performance_metrics'.tr(),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildMetricItem(
                  'provider.dashboard.acceptance_rate'.tr(),
                  '${_calculateAcceptanceRate(bookingProvider)}%',
                  Icons.check_circle,
                  Colors.green,
                ),
                _buildMetricItem(
                  'provider.dashboard.avg_response'.tr(),
                  '${_calculateAvgResponseTime()} ${'common.min'.tr()}',
                  Icons.timer,
                  Colors.blue,
                ),
                _buildMetricItem(
                  'provider.dashboard.completion'.tr(),
                  '${_calculateCompletionRate(bookingProvider)}%',
                  Icons.done_all,
                  Colors.purple,
                ),
                _buildMetricItem(
                  'provider.dashboard.customer_rating'.tr(),
                  '${user?.rating ?? 0.0}',
                  Icons.star,
                  Colors.amber,
                ),
              ],
            ),
            SizedBox(height: 16),
            LinearProgressIndicator(
              value: (user?.rating ?? 0.0) / 5.0,
              backgroundColor: Colors.grey.shade300,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.amber),
            ),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'provider.dashboard.rating_progress'.tr(),
                  style: TextStyle(fontSize: 12, color: AppColors.secondary),
                ),
                Text(
                  '${user?.rating ?? 0.0}/5.0',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricItem(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.onBackground,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: AppColors.secondary,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    String? actionText,
    VoidCallback? onAction,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(icon, size: 60, color: AppColors.secondary),
            SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondary),
            ),
            if (actionText != null) ...[
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: onAction,
                child: Text(actionText),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Helper Methods
  Map<String, dynamic> _getDashboardStats(BookingProvider bookingProvider) {
    return {
      'pendingRequests': bookingProvider.stats['pending'] ?? 0,
      'activeJobs': bookingProvider.stats['confirmed'] ?? 0,
      'totalEarnings': bookingProvider.stats['totalEarnings'] ?? 0,
      'completedJobs': bookingProvider.stats['completed'] ?? 0,
      'totalBookings': bookingProvider.stats['total'] ?? 0,
      'todayEarnings': bookingProvider.stats['todayEarnings'] ?? 0,
      'monthlyEarnings': bookingProvider.stats['monthlyEarnings'] ?? 0,
    };
  }

  List<BookingModel> _getRecentBookings(BookingProvider bookingProvider) {
    return bookingProvider.bookings.take(3).toList();
  }

  List<ServiceModel> _getRecentServices(ProviderProvider providerProvider) {
    return providerProvider.services.take(3).toList();
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return AppColors.pending;
      case 'confirmed':
      case 'accepted':
        return AppColors.confirmed;
      case 'in-progress':
      case 'in_progress':
        return AppColors.inProgress;
      case 'completed':
        return AppColors.completed;
      case 'cancelled':
      case 'rejected':
        return AppColors.cancelled;
      default:
        return AppColors.primary;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.pending;
      case 'confirmed':
      case 'accepted':
        return Icons.check_circle;
      case 'in-progress':
      case 'in_progress':
        return Icons.timer;
      case 'completed':
        return Icons.done_all;
      case 'cancelled':
      case 'rejected':
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }

  double _calculateAcceptanceRate(BookingProvider bookingProvider) {
    int total = bookingProvider.stats['total'] ?? 0;
    int accepted = bookingProvider.stats['confirmed'] ?? 0;
    if (total == 0) return 0.0;
    return ((accepted / total) * 100).roundToDouble();
  }

  int _calculateAvgResponseTime() {
    // Mock calculation - should come from backend
    return 15;
  }

  double _calculateCompletionRate(BookingProvider bookingProvider) {
    int total = bookingProvider.stats['total'] ?? 0;
    int completed = bookingProvider.stats['completed'] ?? 0;
    if (total == 0) return 0.0;
    return ((completed / total) * 100).roundToDouble();
  }

  // Action Methods
  Future<void> _updateAvailability(bool value) async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final user = userProvider.currentUser;
    
    if (user != null) {
      user.isAvailable = value;
      await userProvider.updateUser(user);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value ? 'You are now available for work' : 'You are now unavailable',
          ),
          backgroundColor: value ? Colors.green : Colors.orange,
        ),
      );
    }
  }

  void _toggleServiceStatus(ServiceModel service, bool value) {
    final providerProvider = Provider.of<ProviderProvider>(context, listen: false);
    providerProvider.toggleServiceStatus(service.id, value);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Service ${value ? 'activated' : 'deactivated'}'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showBookingDetails(BookingModel booking) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Booking Details',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Divider(),
            SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.work, color: AppColors.primary),
              title: Text('Service'),
              subtitle: Text(booking.serviceType),
            ),
            ListTile(
              leading: Icon(Icons.person, color: AppColors.primary),
              title: Text('Customer'),
              subtitle: Text(booking.seekerName),
            ),
            ListTile(
              leading: Icon(Icons.calendar_today, color: AppColors.primary),
              title: Text('Date & Time'),
              subtitle: Text('${booking.formattedDate} ${booking.timeSlot}'),
            ),
            ListTile(
              leading: Icon(Icons.attach_money, color: AppColors.primary),
              title: Text('Amount'),
              subtitle: Text('Rs ${booking.totalAmount}'),
            ),
            ListTile(
              leading: Icon(Icons.info, color: _getStatusColor(booking.status)),
              title: Text('Status'),
              subtitle: Text(
                booking.status,
                style: TextStyle(color: _getStatusColor(booking.status)),
              ),
            ),
            SizedBox(height: 20),
            if (booking.status == 'pending')
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _acceptBooking(booking);
                  },
                  child: Text('Accept Booking'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showServiceDetails(ServiceModel service) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Service Details',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Divider(),
            SizedBox(height: 16),
            Text(
              service.title,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Chip(
              label: Text(service.category),
              backgroundColor: AppColors.primary.withOpacity(0.1),
            ),
            SizedBox(height: 16),
            Text(
              service.description,
              style: TextStyle(color: AppColors.secondary),
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Price:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  service.formattedPrice,
                  style: TextStyle(
                    fontSize: 18,
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      // Navigate to edit screen
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddServiceScreen(service: service),
                        ),
                      );
                    },
                    child: Text('Edit'),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _toggleServiceStatus(service, !service.isActive);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: service.isActive ? Colors.red : Colors.green,
                    ),
                    child: Text(service.isActive ? 'Deactivate' : 'Activate'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _acceptBooking(BookingModel booking) {
    final bookingProvider = Provider.of<BookingProvider>(context, listen: false);
    bookingProvider.updateBookingStatus(booking.id, 'confirmed');
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Booking accepted successfully'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature feature coming soon!'),
        backgroundColor: AppColors.info,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Provider Dashboard'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.notifications),
            onPressed: () {
              _showComingSoon('Notifications');
            },
          ),
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadDashboardData,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Consumer3<UserProvider, BookingProvider, ProviderProvider>(
              builder: (context, userProvider, bookingProvider, providerProvider, child) {
                if (bookingProvider.error != null) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error, color: Colors.red, size: 50),
                        SizedBox(height: 16),
                        Text('Error: ${bookingProvider.error}'),
                        SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadDashboardData,
                          child: Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                switch (_currentTab) {
                  case 0:
                    return _buildDashboardTab(userProvider, bookingProvider, providerProvider);
                  case 1:
                    return JobManagementScreen();
                  case 2:
                    return ServiceManagementScreen();
                  case 3:
                    return ProviderProfileScreen();
                  default:
                    return _buildDashboardTab(userProvider, bookingProvider, providerProvider);
                }
              },
            ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.secondary,
        currentIndex: _currentTab,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.work),
            label: 'Jobs',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.build),
            label: 'Services',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
        onTap: (index) {
          setState(() {
            _currentTab = index;
          });
        },
      ),
      floatingActionButton: _currentTab == 0
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddServiceScreen(),
                  ),
                );
              },
              icon: Icon(Icons.add),
              label: Text('Add Service'),
              backgroundColor: AppColors.primary,
            )
          : null,
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}