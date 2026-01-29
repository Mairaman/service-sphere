import 'package:flutter/material.dart';
import 'package:service_sphere/utils/colors.dart';

class AdminBottomNavBar extends StatefulWidget {
  final String currentRoute;
  final VoidCallback? onDashboard;
  final VoidCallback? onUsers;
  final VoidCallback? onProviderVerification;
  final VoidCallback? onCategories;
  final VoidCallback? onReports;
  final VoidCallback? onActivityLogs;

  const AdminBottomNavBar({
    Key? key,
    required this.currentRoute,
    this.onDashboard,
    this.onUsers,
    this.onProviderVerification,
    this.onCategories,
    this.onReports,
    this.onActivityLogs,
  }) : super(key: key);

  @override
  _AdminBottomNavBarState createState() => _AdminBottomNavBarState();
}

class _AdminBottomNavBarState extends State<AdminBottomNavBar> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = _getIndexForRoute(widget.currentRoute);
  }

  int _getIndexForRoute(String route) {
    switch (route) {
      case '/admin-dashboard':
        return 0;
      case '/admin-users':
        return 1;
      case '/admin-provider-verification':
        return 2;
      case '/admin-categories':
        return 3;
      case '/admin-reports':
        return 4;
      case '/admin-activity-logs':
        return 5;
      default:
        return 0;
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });

    switch (index) {
      case 0:
        widget.onDashboard?.call();
        if (widget.currentRoute != '/admin-dashboard') {
          Navigator.pushReplacementNamed(context, '/admin-dashboard');
        }
        break;
      case 1:
        widget.onUsers?.call();
        if (widget.currentRoute != '/admin-users') {
          Navigator.pushReplacementNamed(context, '/admin-users');
        }
        break;
      case 2:
        widget.onProviderVerification?.call();
        if (widget.currentRoute != '/admin-provider-verification') {
          Navigator.pushReplacementNamed(context, '/admin-provider-verification');
        }
        break;
      case 3:
        widget.onCategories?.call();
        if (widget.currentRoute != '/admin-categories') {
          Navigator.pushReplacementNamed(context, '/admin-categories');
        }
        break;
      case 4:
        widget.onReports?.call();
        if (widget.currentRoute != '/admin-reports') {
          Navigator.pushReplacementNamed(context, '/admin-reports');
        }
        break;
      case 5:
        widget.onActivityLogs?.call();
        if (widget.currentRoute != '/admin-activity-logs') {
          Navigator.pushReplacementNamed(context, '/admin-activity-logs');
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      items: <BottomNavigationBarItem>[
        BottomNavigationBarItem(
          icon: const Icon(Icons.dashboard),
          label: 'Dashboard',
          tooltip: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.people),
          label: 'Users',
          tooltip: 'Users Management',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.verified_user),
          label: 'Verification',
          tooltip: 'Provider Verification',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.category),
          label: 'Categories',
          tooltip: 'Categories',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.report),
          label: 'Reports',
          tooltip: 'Reports',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.history),
          label: 'Activity',
          tooltip: 'Activity Logs',
        ),
      ],
      currentIndex: _selectedIndex,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: Colors.grey,
      backgroundColor: Colors.white,
      onTap: _onItemTapped,
      elevation: 8,
    );
  }
}
