// lib/screens/provider/provider_bookings_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../utils/colors.dart';
import '../../services/firestore_paths.dart';

class ProviderBookingsScreen extends StatefulWidget {
  const ProviderBookingsScreen({Key? key}) : super(key: key);

  @override
  _ProviderBookingsScreenState createState() => _ProviderBookingsScreenState();
}

class _ProviderBookingsScreenState extends State<ProviderBookingsScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _bookings = [];
  List<Map<String, dynamic>> _filteredBookings = [];
  bool _isLoading = true;
  String _selectedFilter =
      'all'; // all, pending, accepted, completed, cancelled
  String _selectedTimeFilter = 'all'; // all, today, upcoming, past

  final List<String> _filters = [
    'all',
    'pending',
    'accepted',
    'completed',
    'cancelled',
  ];
  final List<String> _timeFilters = ['all', 'today', 'upcoming', 'past'];

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    if (_auth.currentUser == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
        final snapshot = await _firestore
          .collection(FirestorePaths.bookings)
          .where('providerId', isEqualTo: _auth.currentUser!.uid)
          .orderBy('createdAt', descending: true)
          .get();

      final bookings = snapshot.docs.map((doc) {
        final data = doc.data();
        final bookingDate =
            (data['bookingDate'] as Timestamp?)?.toDate() ?? DateTime.now();
        final isPast = bookingDate.isBefore(DateTime.now());
        final isToday =
            bookingDate.year == DateTime.now().year &&
            bookingDate.month == DateTime.now().month &&
            bookingDate.day == DateTime.now().day;

        return {
          'id': doc.id,
          'seekerId': data['seekerId'],
          'seekerName': data['seekerName'],
          'serviceType': data['serviceType'],
          'description': data['description'] ?? '',
          'bookingDate': bookingDate,
          'formattedDate': DateFormat('dd/MM/yyyy').format(bookingDate),
          'timeSlot': data['timeSlot'],
          'duration': data['duration'] ?? 1,
          'totalAmount': (data['totalAmount'] ?? 0).toDouble(),
          'status': data['status'] ?? 'pending',
          'createdAt': (data['createdAt'] as Timestamp?)?.toDate(),
          'address': data['address'],
          'seekerPhone': data['seekerPhone'],
          'isPaid': data['isPaid'] ?? false,
          'rating': data['rating'],
          'review': data['review'],
          'isPast': isPast,
          'isToday': isToday,
        };
      }).toList();

      setState(() {
        _bookings = bookings;
        _filteredBookings = _applyFilters(bookings);
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading bookings: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _applyFilters(
    List<Map<String, dynamic>> bookings,
  ) {
    List<Map<String, dynamic>> filtered = List.from(bookings);

    // Apply status filter
    if (_selectedFilter != 'all') {
      filtered = filtered
          .where((booking) => booking['status'] == _selectedFilter)
          .toList();
    }

    // Apply time filter
    switch (_selectedTimeFilter) {
      case 'today':
        filtered = filtered.where((booking) => booking['isToday']).toList();
        break;
      case 'upcoming':
        filtered = filtered
            .where((booking) => !booking['isPast'] && !booking['isToday'])
            .toList();
        break;
      case 'past':
        filtered = filtered.where((booking) => booking['isPast']).toList();
        break;
    }

    return filtered;
  }

  Future<void> _updateBookingStatus(String bookingId, String status) async {
    try {
      await _firestore
          .collection(FirestorePaths.bookings)
          .doc(bookingId)
          .update({
            'status': status,
            'updatedAt': DateTime.now().toIso8601String(),
          });

      // Reload bookings
      _loadBookings();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Booking $status'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error updating booking status: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update booking'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _markAsPaid(String bookingId) async {
    try {
      await _firestore
          .collection(FirestorePaths.bookings)
          .doc(bookingId)
          .update({
            'isPaid': true,
            'updatedAt': DateTime.now().toIso8601String(),
          });

      _loadBookings();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Marked as paid'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error marking as paid: $e');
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

  String _getStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'accepted':
        return 'Accepted';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  Widget _buildFilters() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filters', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),

            // Status Filters
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((filter) {
                  return Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        filter == 'all' ? 'All' : _getStatusText(filter),
                      ),
                      selected: _selectedFilter == filter,
                      onSelected: (selected) {
                        setState(() {
                          _selectedFilter = filter;
                          _filteredBookings = _applyFilters(_bookings);
                        });
                      },
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _selectedFilter == filter
                            ? Colors.white
                            : AppColors.onBackground,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            SizedBox(height: 12),

            // Time Filters
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _timeFilters.map((filter) {
                  final labels = {
                    'all': 'All Time',
                    'today': 'Today',
                    'upcoming': 'Upcoming',
                    'past': 'Past',
                  };

                  return Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(labels[filter] ?? filter),
                      selected: _selectedTimeFilter == filter,
                      onSelected: (selected) {
                        setState(() {
                          _selectedTimeFilter = filter;
                          _filteredBookings = _applyFilters(_bookings);
                        });
                      },
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _selectedTimeFilter == filter
                            ? Colors.white
                            : AppColors.onBackground,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingCard(Map<String, dynamic> booking) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    booking['serviceType'],
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                ),
                Chip(
                  label: Text(
                    _getStatusText(booking['status']),
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  backgroundColor: _getStatusColor(booking['status']),
                ),
              ],
            ),
            SizedBox(height: 8),
            Text(
              'Customer: ${booking['seekerName']}',
              style: TextStyle(color: AppColors.secondary),
            ),
            SizedBox(height: 4),
            Text(
              'Date: ${booking['formattedDate']} • Time: ${booking['timeSlot']}',
              style: TextStyle(color: AppColors.secondary),
            ),
            SizedBox(height: 4),
            Text(
              'Address: ${booking['address'] ?? 'Not specified'}',
              style: TextStyle(color: AppColors.secondary),
            ),
            SizedBox(height: 12),
            if (booking['description'].isNotEmpty)
              Text(
                booking['description'],
                style: TextStyle(
                  color: AppColors.secondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Rs ${booking['totalAmount']}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                if (!booking['isPaid'] && booking['status'] == 'completed')
                  Text(
                    'Payment Pending',
                    style: TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12),

            // Action Buttons based on status
            if (booking['status'] == 'pending')
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          _updateBookingStatus(booking['id'], 'accepted'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      child: Text(
                        'Accept',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          _updateBookingStatus(booking['id'], 'cancelled'),
                      child: Text(
                        'Reject',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ),
                ],
              )
            else if (booking['status'] == 'accepted')
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          _updateBookingStatus(booking['id'], 'completed'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      child: Text(
                        'Mark Complete',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          _updateBookingStatus(booking['id'], 'cancelled'),
                      child: Text(
                        'Cancel Booking',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ),
                ],
              )
            else if (booking['status'] == 'completed' && !booking['isPaid'])
              ElevatedButton(
                onPressed: () => _markAsPaid(booking['id']),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  minimumSize: Size(double.infinity, 0),
                ),
                child: Text(
                  'Mark as Paid',
                  style: TextStyle(color: Colors.white),
                ),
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
        title: Text('My Bookings'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: Icon(Icons.refresh), onPressed: _loadBookings),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Filters
                _buildFilters(),
                SizedBox(height: 8),

                // Results Count
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Text(
                        '${_filteredBookings.length} bookings found',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.secondary,
                        ),
                      ),
                      Spacer(),
                      if (_filteredBookings.isNotEmpty)
                        Text(
                          // ignore: avoid_types_as_parameter_names
                          'Total: Rs ${_filteredBookings.fold(0.0, (double sum, booking) => sum + (booking['totalAmount'] as num).toDouble()).toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: 8),

                // Bookings List
                Expanded(
                  child: _filteredBookings.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.list,
                                size: 60,
                                color: AppColors.secondary,
                              ),
                              SizedBox(height: 16),
                              Text(
                                'No bookings found',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.onBackground,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                _selectedFilter != 'all'
                                    ? 'No ${_selectedFilter} bookings'
                                    : 'No bookings yet',
                                style: TextStyle(color: AppColors.secondary),
                              ),
                              SizedBox(height: 24),
                              ElevatedButton(
                                onPressed: _loadBookings,
                                child: Text('Refresh'),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadBookings,
                          child: ListView(
                            padding: EdgeInsets.all(16),
                            children: [
                              ..._filteredBookings
                                  .map((booking) => _buildBookingCard(booking))
                                  .toList(),
                            ],
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}
