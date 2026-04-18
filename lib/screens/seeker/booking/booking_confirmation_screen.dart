import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:service_sphere/models/booking_model.dart';
import 'package:service_sphere/models/service_model.dart';
import 'package:intl/intl.dart';
import '../../../utils/colors.dart';
import '../../../services/booking_service.dart';
import '../../../providers/user_provider.dart';
import 'package:easy_localization/easy_localization.dart';

class BookingConfirmationScreen extends StatefulWidget {
  final Map<String, dynamic> provider;
  final BookingModel? booking;
  final String? category;
  final ServiceModel? service;

  const BookingConfirmationScreen({
    Key? key,
    required this.provider,
    this.booking,
    this.category,
    this.service,
  }) : super(key: key);

  @override
  _BookingConfirmationScreenState createState() => _BookingConfirmationScreenState();
}

class _BookingConfirmationScreenState extends State<BookingConfirmationScreen> {
  final BookingService _bookingService = BookingService();
  
  DateTime _selectedDate = DateTime.now().add(Duration(days: 1));
  String _selectedTimeSlot = '10:00 AM';
  int _duration = 1;
  String _description = '';
  String? _address;
  bool _isLoading = false;
  late String _unitDisplay; // e.g., 'hours', 'days', 'jobs'
  late int _minDuration; // minimum duration based on unit
  late int _maxDuration; // maximum duration based on unit
  
  final List<String> _timeSlots = [
    '09:00 AM', '10:00 AM', '11:00 AM', '12:00 PM',
    '02:00 PM', '03:00 PM', '04:00 PM', '05:00 PM'
  ];
  
  @override
  void initState() {
    super.initState();
    _initializeDurationSettings();
  }
  
  void _initializeDurationSettings() {
    // Set duration display and limits based on service unit
    String serviceUnit = widget.service?.unit ?? 'per hour';
    
    switch(serviceUnit.toLowerCase()) {
      case 'per day':
        _unitDisplay = 'days';
        _minDuration = 1;
        _maxDuration = 30;
        _duration = 1;
        break;
      case 'per week':
        _unitDisplay = 'weeks';
        _minDuration = 1;
        _maxDuration = 12;
        _duration = 1;
        break;
      case 'per month':
        _unitDisplay = 'months';
        _minDuration = 1;
        _maxDuration = 12;
        _duration = 1;
        break;
      case 'per item':
        _unitDisplay = 'items';
        _minDuration = 1;
        _maxDuration = 100;
        _duration = 1;
        break;
      case 'per job':
        _unitDisplay = 'jobs';
        _minDuration = 1;
        _maxDuration = 10;
        _duration = 1;
        break;
      case 'per hour':
      default:
        _unitDisplay = 'hours';
        _minDuration = 1;
        _maxDuration = 8;
        _duration = 1;
        break;
    }
  }

  /// Normalize provider data - convert all values to safe strings
  Map<String, String> _normalizeProviderData(Map<String, dynamic> provider) {
    try {
      String id = '';
      String name = '';
      String phone = '';
      String serviceType = '';
      String category = '';

      // Extract ID safely
      if (provider.containsKey('id')) {
        final val = provider['id'];
        if (val != null && val.toString().trim().isNotEmpty && val.toString() != 'null') {
          id = val.toString().trim();
        }
      }
      if (id.isEmpty && provider.containsKey('uid')) {
        final val = provider['uid'];
        if (val != null && val.toString().trim().isNotEmpty && val.toString() != 'null') {
          id = val.toString().trim();
        }
      }

      // Extract name safely
      if (provider.containsKey('fullName')) {
        final val = provider['fullName'];
        if (val != null && val.toString().trim().isNotEmpty && val.toString() != 'null') {
          name = val.toString().trim();
        }
      }
      if (name.isEmpty && provider.containsKey('name')) {
        final val = provider['name'];
        if (val != null && val.toString().trim().isNotEmpty && val.toString() != 'null') {
          name = val.toString().trim();
        }
      }

      // Extract phone number safely
      if (provider.containsKey('phone')) {
        final val = provider['phone'];
        if (val != null && val.toString().trim().isNotEmpty && val.toString() != 'null') {
          phone = val.toString().trim();
        }
      }
      if (phone.isEmpty && provider.containsKey('phoneNumber')) {
        final val = provider['phoneNumber'];
        if (val != null && val.toString().trim().isNotEmpty && val.toString() != 'null') {
          phone = val.toString().trim();
        }
      }

      // Extract service type - from serviceType field first
      if (provider.containsKey('serviceType')) {
        final val = provider['serviceType'];
        if (val != null && val.toString().trim().isNotEmpty && val.toString() != 'null') {
          serviceType = val.toString().trim();
        }
      }
      // If not found, use category as service type
      if (serviceType.isEmpty && provider.containsKey('category')) {
        final val = provider['category'];
        if (val != null && val.toString().trim().isNotEmpty && val.toString() != 'null') {
          serviceType = val.toString().trim();
        }
      }

      // Extract category - from category field first
      if (provider.containsKey('category')) {
        final val = provider['category'];
        if (val != null && val.toString().trim().isNotEmpty && val.toString() != 'null') {
          category = val.toString().trim();
        }
      }
      // If not found, use widget.category (passed from parent)
      if (category.isEmpty && widget.category != null) {
        category = widget.category!;
      }

      print('📊 Extraction results:');
      print('   id: "$id" (length: ${id.length})');
      print('   name: "$name" (length: ${name.length})');
      print('   phone: "$phone" (length: ${phone.length})');
      print('   serviceType: "$serviceType" (length: ${serviceType.length})');
      print('   category: "$category" (length: ${category.length})');

      return {
        'id': id,
        'name': name,
        'phone': phone,
        'serviceType': serviceType,
        'category': category,
      };
    } catch (e) {
      print('❌ Error normalizing provider data: $e');
      return {
        'id': '',
        'name': '',
        'phone': '',
        'serviceType': '',
        'category': '',
      };
    }
  }

  double get _totalAmount {
    // Use service price if available, otherwise use provider price
    if (widget.service != null && widget.service!.price > 0) {
      return (widget.service!.price * _duration).toDouble();
    }
    
    // Try multiple ways to get price from provider
    final price = widget.provider['price'] ?? 
                      widget.provider['hourlyRate'] ?? 
                      widget.provider['hourly_rate'] ?? 
                      widget.provider['rate'] ?? 
                      0;
    
    final rate = (price is int) ? price : int.tryParse(price.toString()) ?? 0;
    return (rate * _duration).toDouble();
  }

  double get _servicePrice {
    // Get the actual service price per unit
    if (widget.service != null && widget.service!.price > 0) {
      return widget.service!.price.toDouble();
    }
    
    // Fallback to provider price
    final price = widget.provider['price'] ?? 
                      widget.provider['hourlyRate'] ?? 
                      widget.provider['hourly_rate'] ?? 
                      widget.provider['rate'] ?? 
                      0;
    
    return (price is int) ? price.toDouble() : double.tryParse(price.toString()) ?? 0;
  }

  Future<void> _createBooking() async {
    // Validate description first
    final description = _description.trim();
    if (description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('booking.please_describe_service'.tr()),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    print('🔍 Raw provider data: $widget.provider');
    print('🔍 Provider keys: ${widget.provider.keys.toList()}');
    
    // Normalize provider data - ensure all values are safe strings
    final normalizedProvider = _normalizeProviderData(widget.provider);
    print('🔍 Normalized provider data: $normalizedProvider');

    // Safely extract all required fields with fallbacks
    String providerId = normalizedProvider['id'] ?? '';
    String providerName = normalizedProvider['name'] ?? '';
    String providerPhone = normalizedProvider['phone'] ?? '';
    String serviceType = normalizedProvider['serviceType'] ?? '';
    String category = normalizedProvider['category'] ?? '';
    
    // Safely get timeSlot - already initialized to non-null
    String timeSlot = _selectedTimeSlot.isNotEmpty ? _selectedTimeSlot : '10:00 AM';

    print('✅ DEBUG - providerId: "$providerId" (empty: ${providerId.isEmpty})');
    print('✅ DEBUG - providerName: "$providerName" (empty: ${providerName.isEmpty})');
    print('✅ DEBUG - providerPhone: "$providerPhone" (empty: ${providerPhone.isEmpty})');
    print('✅ DEBUG - serviceType: "$serviceType" (empty: ${serviceType.isEmpty})');
    print('✅ DEBUG - category: "$category" (empty: ${category.isEmpty})');
    print('✅ DEBUG - description: "$description" (empty: ${description.isEmpty})');
    print('✅ DEBUG - timeSlot: "$timeSlot" (empty: ${timeSlot.isEmpty})');
    print('✅ DEBUG - _selectedDate: "$_selectedDate"');
    print('✅ DEBUG - _duration: "$_duration"');
    print('✅ DEBUG - _totalAmount: "$_totalAmount"');
    print('✅ DEBUG - _address: "$_address"');

    // Validate critical fields
    if (providerId.isEmpty) {
      print('❌ Provider ID is missing');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('booking.provider_info_incomplete'.tr()),
          backgroundColor: AppColors.error,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    if (providerName.isEmpty) {
      providerName = 'booking.provider'.tr();
    }

    if (serviceType.isEmpty) {
      serviceType = 'services.title'.tr();
    }

    if (category.isEmpty) {
      category = 'common.general'.tr();
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Final validation before calling service
      if (providerId.isEmpty || providerName.isEmpty || serviceType.isEmpty || 
          category.isEmpty || description.isEmpty || timeSlot.isEmpty) {
        throw Exception('❌ VALIDATION FAILED: One or more required fields are empty.\n'
          'providerId: "$providerId" (empty: ${providerId.isEmpty})\n'
          'providerName: "$providerName" (empty: ${providerName.isEmpty})\n'
          'serviceType: "$serviceType" (empty: ${serviceType.isEmpty})\n'
          'category: "$category" (empty: ${category.isEmpty})\n'
          'description: "$description" (empty: ${description.isEmpty})\n'
          'timeSlot: "$timeSlot" (empty: ${timeSlot.isEmpty})');
      }

      print('🔄 Creating booking with: providerId=$providerId, providerName=$providerName, serviceType=$serviceType, category=$category');
      
      // Get seeker info from UserProvider
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final seekerName = userProvider.currentUser?.fullName ?? 'Anonymous Seeker';
      final seekerPhone = userProvider.currentUser?.phone ?? '';
      
      print('👤 Seeker info from UserProvider: name=$seekerName, phone=$seekerPhone');
      print('📅 Duration: $_duration $_unitDisplay (Service Unit: ${widget.service?.unit ?? "per hour"})');
      
      final booking = await _bookingService.createBooking(
        providerId: providerId,
        providerName: providerName,
        serviceType: serviceType,
        category: category,
        description: description,
        bookingDate: _selectedDate,
        timeSlot: timeSlot,
        duration: _duration,
        totalAmount: _totalAmount,
        address: _address,
        providerPhone: providerPhone.isNotEmpty ? providerPhone : null,
        seekerName: seekerName,
        seekerPhone: seekerPhone.isNotEmpty ? seekerPhone : null,
      );

      // Verify booking was created with correct seekerId
      print('✅ ==================== BOOKING CREATED ====================');
      print('✅ Booking ID: ${booking.id}');
      print('✅ Seeker ID: ${booking.seekerId}');
      print('✅ Provider ID: ${booking.providerId}');
      print('✅ Service Type: ${booking.serviceType}');
      print('✅ Category: ${booking.category}');
      print('✅ Status: ${booking.status}');
      print('✅ Created At: ${booking.createdAt}');
      print('✅ Booking Data to be saved: ${booking.toJson()}');
      print('✅ ==============================================================');

      setState(() {
        _isLoading = false;
      });

      // Show success dialog
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text('booking.booking_confirmed'.tr()),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 60),
              SizedBox(height: 16),
              Text(
                'booking.booking_with'.tr(namedArgs: {'name': providerName}),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                '${'booking.booking_id'.tr()}: ${booking.id.substring(0, 8)}...',
                style: TextStyle(fontSize: 12, color: AppColors.secondary),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('booking.view_details'.tr()),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                // The screen will be popped by the code following showDialog
              },
              child: Text('booking.ok'.tr()),
            ),
          ],
        ),
      );

      // Navigate back
      Navigator.pop(context);

    } catch (e, stackTrace) {
      setState(() {
        _isLoading = false;
      });
      
      print('❌ BOOKING ERROR: $e');
      print('Stack trace: $stackTrace');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${'booking.failed_create_booking'.tr()}: ${e.toString()}'),
          backgroundColor: AppColors.error,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );
    
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('booking.title'.tr()),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service and Provider Info Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Provider Avatar
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      backgroundImage: provider['profilePicture'] != null
                          ? NetworkImage(provider['profilePicture'])
                          : null,
                      child: provider['profilePicture'] == null
                          ? Icon(Icons.person, color: AppColors.primary, size: 30)
                          : null,
                    ),
                    SizedBox(width: 16),
                    // Service and Provider Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Service Name
                          Text(
                            widget.service?.title ?? 'Service',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppColors.onBackground,
                            ),
                          ),
                          SizedBox(height: 8),
                          // Category and Price Row
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  widget.service?.category ?? 'Service',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              SizedBox(width: 12),
                              Text(
                                'Rs ${_servicePrice.toStringAsFixed(0)}/${widget.service?.unit ?? 'unit'}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          // Provider Name
                          Text(
                            provider['fullName'] ?? provider['name'] ?? 'Provider',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 13,
                              color: AppColors.onBackground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24),

            // Date Selection
            Text(
              'booking.select_date'.tr(),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: Icon(Icons.calendar_today, color: AppColors.primary),
                title: Text(
                  DateFormat.yMMMMEEEEd(context.locale.toString()).format(_selectedDate),
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                trailing: Icon(Icons.arrow_drop_down),
                onTap: _selectDate,
              ),
            ),
            SizedBox(height: 16),

            // Time Slot Selection
            Text(
              'booking.select_time'.tr(),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _timeSlots.map((time) {
                final isSelected = _selectedTimeSlot == time;
                return ChoiceChip(
                  label: Text(time),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _selectedTimeSlot = time;
                      });
                    }
                  },
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: isSelected ? AppColors.onPrimary : AppColors.onBackground,
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: 16),

            // Duration Selection - Dynamic based on service unit
            Text(
              'Duration (${_unitDisplay})',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.remove_circle),
                  onPressed: _duration > _minDuration ? () {
                    setState(() {
                      _duration--;
                    });
                  } : null,
                  color: _duration > _minDuration ? AppColors.primary : AppColors.secondary,
                ),
                SizedBox(width: 8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    '$_duration ${_unitDisplay}',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                SizedBox(width: 8),
                IconButton(
                  icon: Icon(Icons.add_circle),
                  onPressed: _duration < _maxDuration ? () {
                    setState(() {
                      _duration++;
                    });
                  } : null,
                  color: _duration < _maxDuration ? AppColors.primary : AppColors.secondary,
                ),
                Spacer(),
                Text(
                  'Rs ${(_servicePrice * _duration).toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            SizedBox(height: 24),

            // Service Description
            Text(
              'booking.service_description'.tr(),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: EdgeInsets.all(12),
                child: TextField(
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: 'booking.describe_placeholder'.tr(),
                    hintStyle: TextStyle(color: AppColors.hint, fontSize: 14),
                    border: InputBorder.none,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _description = value;
                    });
                  },
                ),
              ),
            ),
            SizedBox(height: 16),

            // Address (Optional)
            Text(
              'booking.address_optional'.tr(),
              style: TextStyle(fontSize: 14, color: AppColors.secondary),
            ),
            SizedBox(height: 8),
            Card(
              elevation: 1,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: EdgeInsets.all(12),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'booking.address_placeholder'.tr(),
                    hintStyle: TextStyle(color: AppColors.hint),
                    border: InputBorder.none,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _address = value;
                    });
                  },
                ),
              ),
            ),
            SizedBox(height: 32),

            // Price Summary
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('booking.service_cost'.tr(), style: TextStyle(color: AppColors.secondary)),
                        Text('Rs ${(_servicePrice * _duration).toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.w500)),
                      ],
                    ),
                    SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('booking.platform_fee'.tr(), style: TextStyle(color: AppColors.secondary)),
                        Text('Rs 100', style: TextStyle(fontWeight: FontWeight.w500)),
                      ],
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
                          'Rs ${_totalAmount + 100}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24),

            // Confirm Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _createBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                  elevation: 2,
                ),
                child: _isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onPrimary,
                        ),
                      )
                    : Text(
                        'booking.confirm_booking_btn'.tr(),
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            SizedBox(height: 16),

            // Terms Note
            Text(
              'booking.terms_note'.tr(),
              style: TextStyle(
                fontSize: 12,
                color: AppColors.secondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}