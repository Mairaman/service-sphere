import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:intl/intl.dart';
import 'package:service_sphere/models/booking_model.dart';
import '../../../providers/booking_provider.dart';
import '../../../utils/colors.dart';
import '../../../widgets/language_selector_widget.dart';
import 'booking_confirmation_screen.dart';

class CreateBookingScreen extends StatefulWidget {
  final Map<String, dynamic> provider;

  const CreateBookingScreen({Key? key, required this.provider}) : super(key: key);

  @override
  _CreateBookingScreenState createState() => _CreateBookingScreenState();
}

class _CreateBookingScreenState extends State<CreateBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  TextEditingController _descriptionController = TextEditingController();
  TextEditingController _addressController = TextEditingController();
  int _selectedDuration = 2;
  double _serviceFee = 100.0;

  @override
  void initState() {
    super.initState();
    _selectedTime = TimeOfDay(hour: 10, minute: 0);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  double get _hourlyRate => (widget.provider['price'] ?? widget.provider['hourlyRate'] ?? 500).toDouble();
  double get _serviceAmount => _hourlyRate * _selectedDuration;
  double get _totalAmount => _serviceAmount + _serviceFee;

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 30)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay(hour: 10, minute: 0),
    );
    if (picked != null && picked != _selectedTime) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _submitBooking(BuildContext context) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select date and time')),
      );
      return;
    }

    final bookingProvider = Provider.of<BookingProvider>(context, listen: false);

    try {
      BookingModel booking = await bookingProvider.createBooking(
        providerId: widget.provider['id'] ?? 'provider-id',
        providerName: widget.provider['name'] ?? 'Provider',
        serviceType: widget.provider['category'] ?? 'Service',
        category: widget.provider['category'] ?? 'Service',
        description: _descriptionController.text,
        bookingDate: _selectedDate!,
        timeSlot: _selectedTime!.format(context),
        duration: _selectedDuration,
        totalAmount: _totalAmount,
        address: _addressController.text.isNotEmpty ? _addressController.text : null,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Booking created successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Navigate to confirmation screen
      Future.delayed(Duration(seconds: 1), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => BookingConfirmationScreen(
              booking: booking,
              provider: widget.provider,
            ),
          ),
        );
      });

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to create booking: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;

    return Scaffold(
      appBar: AppBar(
        title: Text('booking.title'.tr()),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          LanguageToggleButton(showText: true),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Provider Info Card
              Card(
                elevation: 2,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppColors.primaryVariant,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Icon(Icons.person, color: AppColors.primary),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              provider['name'] ?? 'Provider',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              provider['category'] ?? 'Service Provider',
                              style: TextStyle(color: AppColors.secondary),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Rs ${provider['price'] ?? provider['hourlyRate'] ?? 500} per unit',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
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
              Text('Select Date', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              GestureDetector(
                onTap: () => _selectDate(context),
                child: Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today, color: AppColors.primary),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedDate != null
                              ? DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate!)
                              : 'Tap to select date',
                          style: TextStyle(
                            color: _selectedDate != null
                                ? AppColors.onBackground
                                : AppColors.hint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16),

              // Time Selection
              Text('Select Time', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              GestureDetector(
                onTap: () => _selectTime(context),
                child: Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.access_time, color: AppColors.primary),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedTime != null
                              ? _selectedTime!.format(context)
                              : 'Tap to select time',
                          style: TextStyle(
                            color: _selectedTime != null
                                ? AppColors.onBackground
                                : AppColors.hint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16),

              // Duration Selection
              Text('Duration: $_selectedDuration hours', 
                   style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Slider(
                value: _selectedDuration.toDouble(),
                min: 1,
                max: 8,
                divisions: 7,
                label: '$_selectedDuration hours',
                onChanged: (value) {
                  setState(() {
                    _selectedDuration = value.toInt();
                  });
                },
                activeColor: AppColors.primary,
                inactiveColor: AppColors.border,
              ),
              SizedBox(height: 16),

              // Description
              Text('Service Description', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Describe what service you need...',
                  hintStyle: TextStyle(color: AppColors.hint),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please describe the service';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),

              // Address (Optional)
              Text('Service Address (Optional)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              TextFormField(
                controller: _addressController,
                decoration: InputDecoration(
                  hintText: 'Enter address if different from profile',
                  hintStyle: TextStyle(color: AppColors.hint),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                ),
              ),
              SizedBox(height: 24),

              // Price Breakdown
              Card(
                elevation: 2,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Price Breakdown', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      SizedBox(height: 16),
                      _buildPriceRow('Unit Price', 'Rs $_hourlyRate × $_selectedDuration units', 'Rs $_serviceAmount'),
                      SizedBox(height: 12),
                      _buildPriceRow('Service Fee', 'Platform fee', 'Rs $_serviceFee'),
                      Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total Amount', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text(
                            'Rs $_totalAmount',
                            style: TextStyle(
                              fontSize: 22,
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

              // Submit Button
              Consumer<BookingProvider>(
                builder: (context, bookingProvider, child) {
                  return SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: bookingProvider.isLoading ? null : () => _submitBooking(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: bookingProvider.isLoading
                          ? CircularProgressIndicator(color: Colors.white)
                          : Text(
                              'Confirm Booking - Rs $_totalAmount',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.onPrimary,
                              ),
                            ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriceRow(String label, String description, String price) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontWeight: FontWeight.w500)),
            Text(description, style: TextStyle(fontSize: 12, color: AppColors.secondary)),
          ],
        ),
        Text(price, style: TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}