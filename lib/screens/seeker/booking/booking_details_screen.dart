import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../utils/colors.dart';
import '../../../models/booking_model.dart';
import '../../shared/chat_detail_screen.dart';
import 'package:easy_localization/easy_localization.dart';

class BookingDetailsScreen extends StatefulWidget {
  final String bookingId;

  const BookingDetailsScreen({Key? key, required this.bookingId}) : super(key: key);

  @override
  _BookingDetailsScreenState createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  BookingModel? _booking;
  Map<String, dynamic>? _provider;
  bool _isLoading = true;
  bool _isCancelling = false;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    _loadBookingDetails();
  }

  Future<void> _loadBookingDetails() async {
    try {
      // Load booking
      final bookingDoc = await _firestore
          .collection('bookings')
          .doc(widget.bookingId)
          .get();

      if (!bookingDoc.exists) {
        throw Exception('booking.booking_not_found'.tr());
      }

      final booking = BookingModel.fromFirestore(bookingDoc);
      
      // Load provider details
      final providerDoc = await _firestore
          .collection('users')
          .doc(booking.providerId)
          .get();

      Map<String, dynamic>? provider;
      if (providerDoc.exists) {
        provider = providerDoc.data() as Map<String, dynamic>;
        provider['id'] = providerDoc.id;
      }

      setState(() {
        _booking = booking;
        _provider = provider;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading booking details: $e');
      setState(() {
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('seeker.failed_load_bookings'.tr()),
          backgroundColor: AppColors.error,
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

  Future<void> _updateBookingStatus(String newStatus) async {
    try {
      await _firestore
          .collection('bookings')
          .doc(widget.bookingId)
          .update({
            'status': newStatus,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      // Reload booking
      await _loadBookingDetails();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('booking.update_success'.tr(namedArgs: {'status': newStatus})),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('booking.update_failed'.tr() + ': $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('booking.cancel_booking'.tr()),
        content: Text('booking.cancel_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('common.no'.tr()),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isCancelling = true);
              await _updateBookingStatus('cancelled');
              setState(() => _isCancelling = false);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: _isCancelling
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text('booking.yes_cancel'.tr()),
          ),
        ],
      ),
    );
  }

  void _showCompleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('booking.complete_booking'.tr()),
        content: Text('booking.mark_as_completed'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('common.no'.tr()),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isCompleting = true);
              await _updateBookingStatus('completed');
              setState(() => _isCompleting = false);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: _isCompleting
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text('booking.yes_complete'.tr()),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    if (_booking == null) return SizedBox();
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  _getStatusIcon(_booking!.status),
                  color: _getStatusColor(_booking!.status),
                  size: 40,
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'booking.status'.tr(),
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.secondary,
                        ),
                      ),
                      Text(
                        _booking!.status.toLowerCase().tr(),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: _getStatusColor(_booking!.status),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            if (_booking!.status == 'pending' || _booking!.status == 'confirmed')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _showCancelDialog,
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        side: BorderSide(color: Colors.red),
                      ),
                      child: _isCancelling
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red),
                            )
                          : Text('booking.cancel_booking'.tr(), style: TextStyle(color: Colors.red)),
                    ),
                  ),
                  if (_booking!.status == 'confirmed') ...[
                    SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _showCompleteDialog,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: _isCompleting
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text('booking.mark_complete'.tr()),
                      ),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProviderCard() {
    if (_provider == null) return SizedBox();
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'booking.service_provider'.tr(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(30),
                    image: _provider!['profilePicture'] != null
                        ? DecorationImage(
                            image: NetworkImage(_provider!['profilePicture']),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _provider!['profilePicture'] == null
                      ? Icon(Icons.person, color: AppColors.primary, size: 30)
                      : null,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _provider!['name'] ?? _provider!['fullName'] ?? 'Provider',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _provider!['profession'] ?? 'booking.provider'.tr(),
                        style: TextStyle(color: AppColors.secondary),
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.star, color: Colors.amber, size: 16),
                          SizedBox(width: 4),
                          Text(
                            '${(_provider!['rating'] ?? 0).toStringAsFixed(1)}',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.phone, color: AppColors.primary, size: 16),
                          SizedBox(width: 4),
                          Text(
                            _booking?.providerPhone ?? 'common.not_available'.tr(),
                            style: TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      // Call provider
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('booking.calling_provider'.tr(namedArgs: {'name': _provider?['name'] ?? _provider?['fullName'] ?? _booking?.providerPhone ?? 'booking.provider'.tr()})),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    },
                    icon: Icon(Icons.phone, size: 18),
                    label: Text('booking.call'.tr()),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (_provider != null) {
                        // Ensure provider has required fields
                        final providerId = _provider!['id'] ?? _provider!['uid'] ?? _provider!['providerId'] ?? '';
                        final providerName = _provider!['name'] ?? _provider!['fullName'] ?? 'Provider';
                        
                        if (providerId.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: Provider ID not found'),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }
                        
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChatDetailScreen(
                              provider: {
                                'id': providerId,
                                'name': providerName,
                              },
                            ),
                          ),
                        );
                      }
                    },
                    icon: Icon(Icons.chat, size: 18),
                    label: Text('booking.chat'.tr()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingDetailsCard() {
    if (_booking == null) return SizedBox();
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'booking.booking_details'.tr(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 16),
            
            // Service Info
            _buildDetailRow(
              icon: Icons.build,
              title: 'booking.service'.tr(),
              value: _booking!.serviceType.toLowerCase().tr(),
            ),
            
            // Date
            _buildDetailRow(
              icon: Icons.calendar_today,
              title: 'booking.date'.tr(),
              value: _booking!.formattedDate,
            ),
            
            // Time
            _buildDetailRow(
              icon: Icons.access_time,
              title: 'booking.time_slot'.tr(),
              value: _booking!.timeSlot,
            ),
            
            // Duration
            _buildDetailRow(
              icon: Icons.timer,
              title: 'booking.duration'.tr(),
              value: '${_booking!.duration} ${'booking.hour'.tr()}${_booking!.duration > 1 ? 's' : ''}',
            ),
            
            // Created Date
            _buildDetailRow(
              icon: Icons.schedule,
              title: 'booking.booked_on'.tr(),
              value: DateFormat('MMM dd, yyyy - hh:mm a').format(_booking!.createdAt),
            ),
            
            // Description
            if (_booking!.description.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 16),
                  Text(
                    'booking.description'.tr(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppColors.secondary,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    _booking!.description,
                    style: TextStyle(fontSize: 14),
                  ),
                ],
              ),
            
            // Address
            if (_booking!.address != null && _booking!.address!.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.location_on, size: 20, color: AppColors.secondary),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'booking.address'.tr(),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.secondary,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(_booking!.address!),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.secondary),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.secondary,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentCard() {
    if (_booking == null) return SizedBox();
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'booking.payment_details'.tr(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 16),
            
            _buildPaymentRow(
              label: 'booking.hourly_rate'.tr(),
              value: 'Rs ${(_booking!.totalAmount / _booking!.duration).toStringAsFixed(0)}${'pricing.per_hour'.tr()}',
            ),
            
            _buildPaymentRow(
              label: 'booking.duration'.tr(),
              value: '${_booking!.duration} ${'booking.hour'.tr()}${_booking!.duration > 1 ? 's' : ''}',
            ),
            
            _buildPaymentRow(
              label: 'booking.service_cost'.tr(),
              value: 'Rs ${_booking!.totalAmount}',
            ),
            
            _buildPaymentRow(
              label: 'booking.platform_fee'.tr(),
              value: 'Rs 100',
            ),
            
            Divider(height: 24),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'booking.total_amount'.tr(),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Rs ${_booking!.totalAmount + 100}',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 16),
            
            // Payment Status
            Row(
              children: [
                Icon(
                  _booking!.isPaid ? Icons.check_circle : Icons.payment,
                  color: _booking!.isPaid ? Colors.green : Colors.orange,
                  size: 20,
                ),
                SizedBox(width: 8),
                Text(
                  _booking!.isPaid ? 'booking.paid'.tr() : 'booking.payment_pending'.tr(),
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: _booking!.isPaid ? Colors.green : Colors.orange,
                  ),
                ),
              ],
            ),
            
            if (!_booking!.isPaid && _booking!.status == 'completed')
              Column(
                children: [
                  SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      _showPaymentDialog();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text('booking.make_payment'.tr()),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentRow({required String label, required String value}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: AppColors.secondary)),
          Text(value, style: TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  void _showPaymentDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('booking.make_payment'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${'booking.total_amount'.tr()}: Rs ${(_booking!.totalAmount + 100)}'),
            SizedBox(height: 16),
            Text('booking.select_payment_method'.tr()),
            SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.credit_card),
              title: Text('booking.credit_debit_card'.tr()),
              onTap: () => _processPayment('card'),
            ),
            ListTile(
              leading: Icon(Icons.account_balance),
              title: Text('booking.bank_transfer'.tr()),
              onTap: () => _processPayment('bank'),
            ),
            ListTile(
              leading: Icon(Icons.money),
              title: Text('booking.cash_on_service'.tr()),
              onTap: () => _processPayment('cash'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('booking.cancel'.tr()),
          ),
        ],
      ),
    );
  }

  void _processPayment(String method) {
    Navigator.pop(context);
    
    // Simulate payment processing
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('booking.processing_payment'.tr(namedArgs: {'method': method})),
        backgroundColor: AppColors.primary,
      ),
    );
    
    // In real app, integrate with payment gateway
    Future.delayed(Duration(seconds: 2), () {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('booking.payment_successful'.tr()),
          backgroundColor: Colors.green,
        ),
      );
      
      // Update payment status
      _firestore.collection('bookings').doc(widget.bookingId).update({
        'isPaid': true,
        'paymentMethod': method,
        'paidAt': FieldValue.serverTimestamp(),
      });
      
      _loadBookingDetails();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('booking.booking_details'.tr()),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadBookingDetails,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _booking == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error, size: 64, color: AppColors.error),
                      SizedBox(height: 16),
                      Text(
                        'booking.booking_not_found'.tr(),
                        style: TextStyle(fontSize: 18, color: AppColors.onBackground),
                      ),
                      SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('booking.go_back'.tr()),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Booking ID
                      Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(Icons.receipt, color: AppColors.primary),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Booking ID',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppColors.secondary,
                                      ),
                                    ),
                                    Text(
                                      _booking!.id.substring(0, 8).toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.content_copy),
                                onPressed: () {
                                  // Copy to clipboard
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Booking ID copied'),
                                      backgroundColor: AppColors.primary,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 16),

                      // Status Card
                      _buildStatusCard(),
                      SizedBox(height: 16),

                      // Provider Card
                      _buildProviderCard(),
                      SizedBox(height: 16),

                      // Booking Details
                      _buildBookingDetailsCard(),
                      SizedBox(height: 16),

                      // Payment Details
                      _buildPaymentCard(),
                      SizedBox(height: 32),
                    ],
                  ),
                ),
    );
  }
}