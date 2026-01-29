import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:service_sphere/screens/shared/reviews_screen.dart';
import '../../../services/firestore_paths.dart';
import '../../../utils/colors.dart';
import '../../../models/booking_model.dart';
import '../../../widgets/language_selector_widget.dart';
import 'booking_details_screen.dart';

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({Key? key}) : super(key: key);

  @override
  _BookingHistoryScreenState createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String _selectedFilter = 'all'; // 'all', 'pending', 'confirmed', 'completed', 'cancelled'
  bool _isLoading = false;
  List<BookingModel> _bookings = [];

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    final user = _auth.currentUser;
    if (user == null) {
      print('❌ ERROR: No authenticated user found!');
      setState(() {
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final userId = user.uid;
      print('🔍 ==================== BOOKING HISTORY DEBUG ====================');
      print('🔍 Current User ID: $userId');
      print('🔍 Current User Email: ${user.email}');
      print('🔍 Fetching bookings for seeker: $userId');
      print('🔍 Collection: ${FirestorePaths.bookings}');
      print('🔍 Query Field: ${FirestorePaths.seekerId}');
      print('🔍 Current Filter: ${_selectedFilter}');
      
      // First, let's see ALL bookings in the collection
      final allBookings = await _firestore
          .collection(FirestorePaths.bookings)
          .get();
      
      print('📊 Total bookings in Firestore: ${allBookings.docs.length}');
      for (var doc in allBookings.docs) {
        final data = doc.data() as Map<String, dynamic>;
        print('   📋 Booking ${doc.id}: seekerId="${data['seekerId']}", providerId="${data['providerId']}", status="${data['status']}"');
      }
      
      // Build query with all WHERE clauses first, then ORDER BY
      // This is important for Firestore index matching
      Query query = _firestore
          .collection(FirestorePaths.bookings)
          .where(FirestorePaths.seekerId, isEqualTo: userId);
      
      print('🔍 Query Step 1: WHERE seekerId = $userId');
      
      // Add status filter BEFORE orderBy if present
      if (_selectedFilter != 'all') {
        print('🔍 Query Step 2: Adding WHERE status = $_selectedFilter');
        query = query.where(FirestorePaths.status, isEqualTo: _selectedFilter);
        print('📌 NOTE: This query requires index: seekerId ASC + status ASC + createdAt DESC');
      } else {
        print('🔍 Query Step 2: No status filter (all statuses)');
        print('📌 NOTE: This query requires index: seekerId ASC + createdAt DESC');
      }
      
      // Try to add ordering - if it fails due to missing index, sort in code
      bool orderBySuccess = false;
      try {
        print('🔍 Query Step 3: Attempting to add ORDER BY createdAt DESC');
        query = query.orderBy(FirestorePaths.createdAt, descending: true);
        orderBySuccess = true;
        print('✅ ORDER BY added successfully (index exists)');
      } catch (e) {
        print('⚠️ WARNING: Could not add ORDER BY - will sort results in code');
        print('⚠️ This means the Firestore composite index may still be building');
        print('⚠️ Error details: $e');
      }
      
      print('🔍 Executing query...');
      
      final snapshot = await query.get();
      print('✅ Query executed successfully! Returned: ${snapshot.docs.length} bookings');
      
      // Get the docs list and sort if needed
      List<QueryDocumentSnapshot<Object?>> docs = snapshot.docs;
      
      if (!orderBySuccess && docs.isNotEmpty) {
        print('🔄 Sorting ${docs.length} results in code (ORDER BY not available from Firestore)');
        docs = docs.toList(); // Create a copy we can sort
        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aDate = aData['createdAt'] as Timestamp?;
          final bDate = bData['createdAt'] as Timestamp?;
          if (aDate == null || bDate == null) return 0;
          return bDate.compareTo(aDate); // descending order
        });
        print('✅ Sorted ${docs.length} documents in code');
      }
      
      // Debug each returned booking
      for (var doc in docs) {
        final data = doc.data() as Map<String, dynamic>;
        print('   ✅ Found booking ${doc.id}: seekerId="${data['seekerId']}", status="${data['status']}", createdAt="${data['createdAt']}"');
      }
      
      final bookings = docs.map((doc) {
        try {
          return BookingModel.fromFirestore(doc);
        } catch (e) {
          print('❌ ERROR parsing booking ${doc.id}: $e');
          rethrow;
        }
      }).toList();

      print('✅ Successfully loaded: ${bookings.length} bookings');
      print('🔍 ==============================================================');
      
      setState(() {
        _bookings = bookings;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      print('❌ ERROR loading bookings: $e');
      print('❌ Stack trace: ${StackTrace.current}');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('booking.failed_load_bookings'.tr()),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
          action: SnackBarAction(
             label: 'booking.retry'.tr(),
             textColor: Colors.white,
             onPressed: _loadBookings,
          ),
        ),
      );
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'completed':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      case 'in-progress':
        return Colors.purple;
      default:
        return AppColors.primary;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return Icons.check_circle;
      case 'pending':
        return Icons.access_time;
      case 'completed':
        return Icons.done_all;
      case 'cancelled':
        return Icons.cancel;
      case 'in-progress':
        return Icons.hourglass_bottom;
      default:
        return Icons.info;
    }
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedFilter = value;
          });
          _loadBookings();
        }
      },
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.onPrimary : AppColors.onBackground,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('booking.my_bookings'.tr()),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadBookings,
          ),
          LanguageToggleButton(showText: true),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          Padding(
            padding: EdgeInsets.all(16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('booking.all'.tr(), 'all'),
                  SizedBox(width: 8),
                  _buildFilterChip('booking.pending'.tr(), 'pending'),
                  SizedBox(width: 8),
                  _buildFilterChip('booking.confirmed'.tr(), 'confirmed'),
                  SizedBox(width: 8),
                  _buildFilterChip('booking.in_progress'.tr(), 'in-progress'),
                  SizedBox(width: 8),
                  _buildFilterChip('booking.completed'.tr(), 'completed'),
                  SizedBox(width: 8),
                  _buildFilterChip('booking.cancelled'.tr(), 'cancelled'),
                ],
              ),
            ),
          ),

          // Bookings List
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _bookings.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.history,
                              size: 80,
                              color: AppColors.secondary.withOpacity(0.5),
                            ),
                            SizedBox(height: 16),
                            Text(
                              'booking.no_bookings'.tr(),
                              style: TextStyle(
                                fontSize: 18,
                                color: AppColors.onBackground,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              _selectedFilter == 'all'
                                  ? 'booking.no_bookings_made'.tr()
                                  : 'booking.no_bookings_filter'.tr(namedArgs: {'filter': _selectedFilter}),
                              style: TextStyle(
                                color: AppColors.secondary,
                              ),
                            ),
                            SizedBox(height: 16),
                            if (_selectedFilter != 'all')
                              ElevatedButton(
                                onPressed: () {
                                  setState(() {
                                    _selectedFilter = 'all';
                                  });
                                  _loadBookings();
                                },
                                child: Text('booking.show_all_bookings'.tr()),
                              ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadBookings,
                        child: ListView.separated(
                          padding: EdgeInsets.all(16),
                          itemCount: _bookings.length,
                          separatorBuilder: (context, index) => SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final booking = _bookings[index];
                            return _buildBookingCard(booking);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingCard(BookingModel booking) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => BookingDetailsScreen(bookingId: booking.id),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      booking.serviceType,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.onBackground,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _getStatusColor(booking.status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _getStatusColor(booking.status).withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getStatusIcon(booking.status),
                          size: 14,
                          color: _getStatusColor(booking.status),
                        ),
                        SizedBox(width: 4),
                        Text(
                          booking.status.toLowerCase().tr(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _getStatusColor(booking.status),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),

              // Provider info
              Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primary.withOpacity(0.1),
                    child: Icon(
                      Icons.person,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          booking.providerName,
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: AppColors.onBackground,
                          ),
                        ),
                        if (booking.seekerPhone != null)
                          Text(
                            booking.seekerPhone!,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.secondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),

              // Date and Time
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 16, color: AppColors.secondary),
                  SizedBox(width: 8),
                  Text(
                    booking.formattedDate,
                    style: TextStyle(color: AppColors.onBackground),
                  ),
                  SizedBox(width: 16),
                  Icon(Icons.access_time, size: 16, color: AppColors.secondary),
                  SizedBox(width: 8),
                  Text(
                    booking.timeSlot,
                    style: TextStyle(color: AppColors.onBackground),
                  ),
                ],
              ),
              SizedBox(height: 8),

              // Duration and Price
              Row(
                children: [
                  Icon(Icons.timer, size: 16, color: AppColors.secondary),
                  SizedBox(width: 8),
                  Text(
                    '${booking.duration} ${booking.duration > 1 ? 'booking.hours'.tr() : 'booking.hour'.tr()}',
                    style: TextStyle(color: AppColors.onBackground),
                  ),
                  Spacer(),
                  Text(
                    'Rs ${booking.totalAmount}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),

              // Address if available
              if (booking.address != null && booking.address!.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.location_on, size: 16, color: AppColors.secondary),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            booking.address!,
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.onBackground,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

              // Description if available
              if (booking.description.isNotEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 12),
                    Text(
                      booking.description,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.secondary,
                        fontStyle: FontStyle.italic,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),

              // Action buttons based on status
              if (booking.status == 'pending' || booking.status == 'confirmed')
                Column(
                  children: [
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              _showCancelDialog(booking);
                            },
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              side: BorderSide(color: Colors.red),
                            ),
                            child: Text(
                              'booking.cancel'.tr(),
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ),
                        if (booking.status == 'confirmed') ...[
                          SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                // Start chat or call provider
                                _contactProvider(booking);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Text('booking.contact'.tr()),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),

              // Leave review for completed bookings
              if (booking.status == 'completed' && (booking.rating ?? 0) == 0) ...[
                SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ReviewsScreen(
                            booking: booking,
                          ),
                        ),
                      );
                    },
                    icon: Icon(Icons.reviews, size: 16),
                    label: Text('booking.leave_review'.tr()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                      minimumSize: Size(double.infinity, 40),
                    ),
                  ),
                ),
              ] else if (booking.rating != null && booking.rating! > 0) ...[
                SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.star, color: Colors.amber, size: 16),
                    SizedBox(width: 4),
                    Text('booking.you_rated_stars'.tr(namedArgs: {'rating': booking.rating.toString()})),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showCancelDialog(BookingModel booking) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('booking.cancel_booking'.tr()),
        content: Text('booking.cancel_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('booking.no'.tr()),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _cancelBooking(booking.id);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('booking.yes_cancel'.tr()),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelBooking(String bookingId) async {
    try {
      await _firestore
          .collection('bookings')
          .doc(bookingId)
          .update({
            'status': 'cancelled',
            'updatedAt': FieldValue.serverTimestamp(),
          });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('booking.booking_cancelled'.tr()),
          backgroundColor: Colors.green,
        ),
      );

      _loadBookings();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${'booking.cancel_failed'.tr()}: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _contactProvider(BookingModel booking) {
    // This would open chat or initiate call
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('booking.contact_provider'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${'booking.provider_name'.tr()}: ${booking.providerName}'),
            if (booking.providerPhone != null)
              Text('Phone: ${booking.providerPhone}'),
            SizedBox(height: 16),
            Text('${'booking.how_contact'.tr()}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('booking.cancel'.tr()),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to chat screen
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('booking.opening_chat'.tr()),
                  backgroundColor: AppColors.primary,
                ),
              );
            },
            child: Text('booking.chat'.tr()),
          ),
          if (booking.providerPhone != null)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                // Make phone call
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('booking.calling'.tr(namedArgs: {'phone': booking.providerPhone ?? ''})),
                    backgroundColor: AppColors.primary,
                  ),
                );
              },
              child: Text('booking.call'.tr()),
            ),
        ],
      ),
    );
  }
}