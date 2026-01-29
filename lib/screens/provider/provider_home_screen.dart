// lib/screens/provider/provider_home_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:service_sphere/screens/provider/earnings_screen.dart';
import 'package:service_sphere/screens/provider/provider_booking_screen.dart';
import 'package:service_sphere/screens/provider/provider_settings_screen.dart';
import '../../utils/colors.dart';
import '../../services/firestore_paths.dart';
import 'my_services_screen.dart';

class ProviderHomeScreen extends StatefulWidget {
  const ProviderHomeScreen({Key? key}) : super(key: key);

  @override
  _ProviderHomeScreenState createState() => _ProviderHomeScreenState();
}

class _ProviderHomeScreenState extends State<ProviderHomeScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  Map<String, dynamic> _providerData = {};
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _recentBookings = [];
  bool _isLoading = true;
  bool _isAvailable = true;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadProviderData();
  }

  Future<void> _loadProviderData() async {
    if (_auth.currentUser == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Load provider data
      final providerDoc = await _firestore
          .collection(FirestorePaths.providers)
          .doc(_auth.currentUser!.uid)
          .get();

      if (providerDoc.exists) {
        _providerData = providerDoc.data() as Map<String, dynamic>;
        _isAvailable = _providerData['isAvailable'] ?? true;
      }

      // Load stats
      await _loadStats();

      // Load recent bookings
      await _loadRecentBookings();
    } catch (e) {
      print('Error loading provider data: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadStats() async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = DateTime(today.year, today.month, today.day, 23, 59, 59);

      // Today's bookings
      final todayBookings = await _firestore
          .collection(FirestorePaths.bookings)
          .where('providerId', isEqualTo: _auth.currentUser!.uid)
          .where('bookingDate', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('bookingDate', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
          .get();

      // All bookings stats
      final allBookings = await _firestore
          .collection(FirestorePaths.bookings)
          .where('providerId', isEqualTo: _auth.currentUser!.uid)
          .get();

      // Calculate stats
      int total = allBookings.docs.length;
      int pending = allBookings.docs.where((doc) => doc['status'] == 'pending').length;
      int accepted = allBookings.docs.where((doc) => doc['status'] == 'accepted').length;
      int completed = allBookings.docs.where((doc) => doc['status'] == 'completed').length;
      int cancelled = allBookings.docs.where((doc) => doc['status'] == 'cancelled').length;

      // Calculate earnings (only completed and paid bookings)
      double totalEarnings = allBookings.docs.fold(0, (sum, doc) {
        if (doc['status'] == 'completed' && doc['isPaid'] == true) {
          return sum + (doc['totalAmount'] ?? 0).toDouble();
        }
        return sum;
      });

      setState(() {
        _stats = {
          'todayBookings': todayBookings.docs.length,
          'total': total,
          'pending': pending,
          'accepted': accepted,
          'completed': completed,
          'cancelled': cancelled,
          'totalEarnings': totalEarnings,
        };
      });
    } catch (e) {
      print('Error loading stats: $e');
    }
  }

  Future<void> _loadRecentBookings() async {
    try {
      final snapshot = await _firestore
          .collection(FirestorePaths.bookings)
          .where('providerId', isEqualTo: _auth.currentUser!.uid)
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get();

      setState(() {
        _recentBookings = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'serviceType': data['serviceType'],
            'seekerName': data['seekerName'],
            'date': DateFormat('dd/MM/yyyy').format((data['bookingDate'] as Timestamp).toDate()),
            'time': data['timeSlot'],
            'amount': data['totalAmount'],
            'status': data['status'],
          };
        }).toList();
      });
    } catch (e) {
      print('Error loading recent bookings: $e');
    }
  }

  Future<void> _toggleAvailability() async {
    try {
      await _firestore
          .collection(FirestorePaths.providers)
          .doc(_auth.currentUser!.uid)
          .update({
            'isAvailable': !_isAvailable,
            'updatedAt': DateTime.now().toIso8601String(),
          });

      setState(() {
        _isAvailable = !_isAvailable;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isAvailable 
              ? 'You are now available for work'
              : 'You are now unavailable',
          ),
          backgroundColor: _isAvailable ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      print('Error toggling availability: $e');
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'accepted':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return AppColors.primary;
    }
  }

  void _updateBookingStatus(String bookingId, String status) async {
    try {
      await _firestore
          .collection(FirestorePaths.bookings)
          .doc(bookingId)
          .update({
            'status': status,
            'updatedAt': DateTime.now().toIso8601String(),
          });

      // Reload data
      _loadStats();
      _loadRecentBookings();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Booking status updated'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error updating booking status: $e');
    }
  }

  Widget _buildDashboard() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Card
          Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: AppColors.primaryVariant,
                    backgroundImage: _providerData['profilePicture'] != null
                        ? NetworkImage(_providerData['profilePicture'])
                        : null,
                    child: _providerData['profilePicture'] == null
                        ? Icon(Icons.person, color: AppColors.primary, size: 30)
                        : null,
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _providerData['fullName'] ?? 'Provider',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onBackground,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          _providerData['profession'] ?? 'Service Provider',
                          style: TextStyle(
                            color: AppColors.secondary,
                          ),
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.star, color: Colors.amber, size: 16),
                            SizedBox(width: 4),
                            Text(
                              '${(_providerData['rating'] ?? 0).toStringAsFixed(1)} • ${_providerData['totalJobs'] ?? 0} jobs',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.onBackground,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      Switch(
                        value: _isAvailable,
                        onChanged: (value) => _toggleAvailability(),
                        activeColor: Colors.green,
                      ),
                      Text(
                        _isAvailable ? 'Online' : 'Offline',
                        style: TextStyle(
                          fontSize: 12,
                          color: _isAvailable ? Colors.green : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 20),

          // Stats Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              _buildStatCard(
                'Today',
                _stats['todayBookings'].toString(),
                Icons.today,
                Colors.blue,
              ),
              _buildStatCard(
                'Pending',
                _stats['pending'].toString(),
                Icons.pending_actions,
                Colors.orange,
              ),
              _buildStatCard(
                'Earnings',
                'Rs ${(_stats['totalEarnings'] ?? 0).toStringAsFixed(0)}',
                Icons.attach_money,
                Colors.green,
              ),
              _buildStatCard(
                'Completed',
                _stats['completed'].toString(),
                Icons.check_circle,
                Colors.purple,
              ),
            ],
          ),
          SizedBox(height: 24),

          // Quick Actions
          Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.onBackground,
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  'My Services',
                  Icons.home_repair_service,
                  () => _navigateToScreen(1),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  'Bookings',
                  Icons.calendar_today,
                  () => _navigateToScreen(2),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  'Earnings',
                  Icons.bar_chart,
                  () => _navigateToScreen(3),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildActionButton(
                  'Messages',
                  Icons.chat,
                  () {
                    // Navigate to chat screen
                  },
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  'Schedule',
                  Icons.schedule,
                  () {
                    // Navigate to schedule screen
                  },
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _buildActionButton(
                  'Settings',
                  Icons.settings,
                  () => _navigateToScreen(4),
                ),
              ),
            ],
          ),
          SizedBox(height: 24),

          // Recent Bookings
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Bookings',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onBackground,
                ),
              ),
              TextButton(
                onPressed: () => _navigateToScreen(2),
                child: Text('View All'),
              ),
            ],
          ),
          SizedBox(height: 12),
          if (_recentBookings.isEmpty)
            Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.list, color: AppColors.secondary, size: 40),
                    SizedBox(height: 12),
                    Text(
                      'No bookings yet',
                      style: TextStyle(color: AppColors.secondary),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._recentBookings.map((booking) => _buildBookingCard(booking)).toList(),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(String text, IconData icon, VoidCallback onTap) {
    return Card(
      elevation: 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primary, size: 24),
              SizedBox(height: 8),
              Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onBackground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBookingCard(Map<String, dynamic> booking) {
    return Card(
      margin: EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _getStatusColor(booking['status']).withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(
            Icons.work,
            color: _getStatusColor(booking['status']),
          ),
        ),
        title: Text(booking['serviceType']),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Customer: ${booking['seekerName']}'),
            SizedBox(height: 2),
            Text('${booking['date']} • ${booking['time']}'),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Rs ${booking['amount']}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
            SizedBox(height: 4),
            Chip(
              label: Text(
                booking['status'],
                style: TextStyle(fontSize: 10, color: Colors.white),
              ),
              backgroundColor: _getStatusColor(booking['status']),
              padding: EdgeInsets.symmetric(horizontal: 8),
            ),
          ],
        ),
        onTap: () {
          _showBookingActions(booking);
        },
      ),
    );
  }

  void _showBookingActions(Map<String, dynamic> booking) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.info, color: AppColors.primary),
              title: Text('Booking Details'),
              onTap: () {
                Navigator.pop(context);
                _showBookingDetails(booking);
              },
            ),
            if (booking['status'] == 'pending')
              ListTile(
                leading: Icon(Icons.check, color: Colors.green),
                title: Text('Accept Booking'),
                onTap: () {
                  Navigator.pop(context);
                  _updateBookingStatus(booking['id'], 'accepted');
                },
              ),
            if (booking['status'] == 'pending')
              ListTile(
                leading: Icon(Icons.close, color: Colors.red),
                title: Text('Reject Booking'),
                onTap: () {
                  Navigator.pop(context);
                  _updateBookingStatus(booking['id'], 'cancelled');
                },
              ),
            if (booking['status'] == 'accepted')
              ListTile(
                leading: Icon(Icons.done_all, color: Colors.green),
                title: Text('Mark as Completed'),
                onTap: () {
                  Navigator.pop(context);
                  _updateBookingStatus(booking['id'], 'completed');
                },
              ),
            ListTile(
              leading: Icon(Icons.chat, color: AppColors.primary),
              title: Text('Message Customer'),
              onTap: () {
                Navigator.pop(context);
                // Navigate to chat
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showBookingDetails(Map<String, dynamic> booking) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Booking Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Service: ${booking['serviceType']}'),
              SizedBox(height: 8),
              Text('Customer: ${booking['seekerName']}'),
              SizedBox(height: 8),
              Text('Date: ${booking['date']}'),
              SizedBox(height: 8),
              Text('Time: ${booking['time']}'),
              SizedBox(height: 8),
              Text('Amount: Rs ${booking['amount']}'),
              SizedBox(height: 8),
              Text('Status: ${booking['status']}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  void _navigateToScreen(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _currentIndex == 0
            ? Text('Provider Dashboard')
            : _currentIndex == 1
                ? Text('My Services')
                : _currentIndex == 2
                    ? Text('My Bookings')
                    : _currentIndex == 3
                        ? Text('Earnings')
                        : Text('Settings'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          if (_currentIndex == 0)
            IconButton(
              icon: Icon(Icons.refresh),
              onPressed: _loadProviderData,
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _currentIndex == 0
              ? _buildDashboard()
              : _currentIndex == 1
                  ? MyServicesScreen()
                  : _currentIndex == 2
                      ? ProviderBookingsScreen()
                      : _currentIndex == 3
                          ? EarningsScreen()
                          : ProviderSettingsScreen(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _navigateToScreen,
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.secondary,
        type: BottomNavigationBarType.fixed,
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.home_repair_service),
            label: 'Services',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.work),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.attach_money),
            label: 'Earnings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}