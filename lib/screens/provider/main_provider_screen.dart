// lib/screens/provider/main_provider_screen.dart
import 'package:flutter/material.dart';
import 'package:service_sphere/screens/provider/job_management_screen.dart';
import 'package:service_sphere/screens/provider/provider_booking_screen.dart';
import 'package:service_sphere/utils/colors.dart';
import 'provider_dashboard.dart';
import 'my_services_screen.dart';
import 'earnings_screen.dart';
import 'provider_profile_screen.dart';
import 'provider_schedule_screen.dart';
import 'provider_portfolio_screen.dart';

class MainProviderScreen extends StatefulWidget {
  const MainProviderScreen({Key? key}) : super(key: key);

  @override
  _MainProviderScreenState createState() => _MainProviderScreenState();
}

class _MainProviderScreenState extends State<MainProviderScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    ProviderDashboard(),      // Index 0
    JobManagementScreen(),    // Index 1 (from your code)
    EarningsScreen(),         // Index 2
    ProviderProfileScreen(),  // Index 3
  ];

  final List<String> _appBarTitles = [
    'Provider Dashboard',
    'Job Management',
    'Earnings & Payments',
    'My Profile',
  ];

  void _onItemTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _openMoreMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.schedule, color: AppColors.primary),
              title: Text('My Schedule'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ProviderScheduleScreen()),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.photo_library, color: AppColors.primary),
              title: Text('My Portfolio'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ProviderPortfolioScreen()),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.home_repair_service, color: AppColors.primary),
              title: Text('My Services'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => MyServicesScreen()),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.book_online, color: AppColors.primary),
              title: Text('My Bookings'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ProviderBookingsScreen()),
                );
              },
            ),
            Divider(),
            ListTile(
              leading: Icon(Icons.settings, color: AppColors.secondary),
              title: Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                // Navigate to settings
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_appBarTitles[_currentIndex]),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          if (_currentIndex == 0) // Only on dashboard
            IconButton(
              icon: Icon(Icons.more_vert),
              onPressed: () => _openMoreMenu(context),
            ),
        ],
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.secondary,
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        onTap: _onItemTapped,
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
            icon: Icon(Icons.attach_money),
            label: 'Earnings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}