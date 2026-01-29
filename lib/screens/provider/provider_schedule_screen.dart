// lib/screens/provider/provider_schedule_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart'; // Add to pubspec.yaml: table_calendar: ^3.0.9

class ProviderScheduleScreen extends StatefulWidget {
  const ProviderScheduleScreen({Key? key}) : super(key: key);

  @override
  _ProviderScheduleScreenState createState() => _ProviderScheduleScreenState();
}

class _ProviderScheduleScreenState extends State<ProviderScheduleScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  
  Map<DateTime, List<Map<String, dynamic>>> _events = {};
  Map<String, Map<String, dynamic>> _workingHours = {};
  
  bool _isLoading = true;
  bool _isEditingHours = false;
  
  // Time controllers
  final Map<String, TextEditingController> _startTimeControllers = {};
  final Map<String, TextEditingController> _endTimeControllers = {};
  final Map<String, bool> _dayEnabled = {};

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    _loadSchedule();
    _initializeDayControllers();
  }

  void _initializeDayControllers() {
    final days = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
    for (var day in days) {
      _startTimeControllers[day] = TextEditingController(text: '09:00');
      _endTimeControllers[day] = TextEditingController(text: '17:00');
      _dayEnabled[day] = day != 'saturday' && day != 'sunday';
    }
  }

  Future<void> _loadSchedule() async {
    if (_auth.currentUser == null) return;

    setState(() => _isLoading = true);

    try {
      // Load working hours
      final providerDoc = await _firestore
          .collection('providers')
          .doc(_auth.currentUser!.uid)
          .get();

      if (providerDoc.exists) {
        final data = providerDoc.data() as Map<String, dynamic>;
        if (data['workingHours'] != null) {
          _workingHours = Map<String, Map<String, dynamic>>.from(data['workingHours']);
          
          // Update controllers with saved hours
          _workingHours.forEach((day, hours) {
            if (_startTimeControllers.containsKey(day)) {
              _startTimeControllers[day]!.text = hours['start'] ?? '09:00';
            }
            if (_endTimeControllers.containsKey(day)) {
              _endTimeControllers[day]!.text = hours['end'] ?? '17:00';
            }
            if (_dayEnabled.containsKey(day)) {
              _dayEnabled[day] = hours['enabled'] ?? false;
            }
          });
        }
      }

      // Load bookings for calendar
      final bookingsSnapshot = await _firestore
          .collection('bookings')
          .where('providerId', isEqualTo: _auth.currentUser!.uid)
          .where('status', whereIn: ['pending', 'confirmed'])
          .get();

      _events = {};
      for (var doc in bookingsSnapshot.docs) {
        final data = doc.data();
        final bookingDate = (data['bookingDate'] as Timestamp).toDate();
        final dateKey = DateTime(bookingDate.year, bookingDate.month, bookingDate.day);
        
        if (!_events.containsKey(dateKey)) {
          _events[dateKey] = [];
        }
        
        _events[dateKey]!.add({
          'id': doc.id,
          'title': data['serviceType'],
          'time': data['timeSlot'],
          'status': data['status'],
          'customer': data['seekerName'],
        });
      }

      setState(() => _isLoading = false);
    } catch (e) {
      print('Error loading schedule: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveWorkingHours() async {
    if (_auth.currentUser == null) return;

    try {
      final Map<String, Map<String, dynamic>> updatedHours = {};
      
      final days = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
      for (var day in days) {
        updatedHours[day] = {
          'start': _startTimeControllers[day]!.text,
          'end': _endTimeControllers[day]!.text,
          'enabled': _dayEnabled[day] ?? false,
        };
      }

      await _firestore
          .collection('providers')
          .doc(_auth.currentUser!.uid)
          .update({
            'workingHours': updatedHours,
            'updatedAt': DateTime.now().toIso8601String(),
          });

      setState(() {
        _workingHours = updatedHours;
        _isEditingHours = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Working hours saved successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error saving working hours: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save working hours'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _blockDate(DateTime date) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Block Date'),
        content: Text('Block ${DateFormat('MMM d, yyyy').format(date)} from bookings?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Add to blocked dates
              _addBlockedDate(date);
            },
            child: Text('Block Date'),
          ),
        ],
      ),
    );
  }

  Future<void> _addBlockedDate(DateTime date) async {
    if (_auth.currentUser == null) return;

    try {
      await _firestore
          .collection('providers')
          .doc(_auth.currentUser!.uid)
          .update({
            'blockedDates': FieldValue.arrayUnion([Timestamp.fromDate(date)]),
            'updatedAt': DateTime.now().toIso8601String(),
          });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Date blocked successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error blocking date: $e');
    }
  }

  List<Widget> _getEventsForDay(DateTime day) {
    final dateKey = DateTime(day.year, day.month, day.day);
    final events = _events[dateKey] ?? [];
    
    return events.map((event) {
      return Card(
        margin: EdgeInsets.symmetric(vertical: 4),
        child: ListTile(
          leading: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: event['status'] == 'confirmed' ? Colors.green : Colors.orange,
            ),
          ),
          title: Text(event['title']),
          subtitle: Text('${event['time']} • ${event['customer']}'),
          trailing: Icon(Icons.arrow_forward_ios, size: 16),
          onTap: () {
            // Navigate to booking details
          },
        ),
      );
    }).toList();
  }

  Widget _buildWorkingHoursEditor() {
    final days = [
      {'key': 'monday', 'label': 'Monday'},
      {'key': 'tuesday', 'label': 'Tuesday'},
      {'key': 'wednesday', 'label': 'Wednesday'},
      {'key': 'thursday', 'label': 'Thursday'},
      {'key': 'friday', 'label': 'Friday'},
      {'key': 'saturday', 'label': 'Saturday'},
      {'key': 'sunday', 'label': 'Sunday'},
    ];

    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Working Hours',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onBackground,
                  ),
                ),
                IconButton(
                  icon: Icon(_isEditingHours ? Icons.save : Icons.edit),
                  onPressed: () {
                    if (_isEditingHours) {
                      _saveWorkingHours();
                    } else {
                      setState(() => _isEditingHours = true);
                    }
                  },
                ),
              ],
            ),
            SizedBox(height: 16),
            
            ...days.map((day) {
              final key = day['key']!;
              return Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        day['label']!,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: AppColors.onBackground,
                        ),
                      ),
                    ),
                    if (_isEditingHours)
                      Switch(
                        value: _dayEnabled[key] ?? false,
                        onChanged: (value) {
                          setState(() {
                            _dayEnabled[key] = value;
                          });
                        },
                        activeColor: AppColors.primary,
                      )
                    else
                      Container(
                        width: 50,
                        alignment: Alignment.center,
                        child: Text(
                          _dayEnabled[key] ?? false ? 'ON' : 'OFF',
                          style: TextStyle(
                            color: (_dayEnabled[key] ?? false) ? Colors.green : Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    
                    SizedBox(width: 16),
                    
                    if (_dayEnabled[key] ?? false)
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _startTimeControllers[key],
                                enabled: _isEditingHours,
                                decoration: InputDecoration(
                                  labelText: 'Start',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 8),
                                ),
                              ),
                            ),
                            SizedBox(width: 8),
                            Text('to', style: TextStyle(color: AppColors.secondary)),
                            SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _endTimeControllers[key],
                                enabled: _isEditingHours,
                                decoration: InputDecoration(
                                  labelText: 'End',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Expanded(
                        child: Text(
                          'Not working',
                          style: TextStyle(color: AppColors.hint),
                        ),
                      ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Schedule'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadSchedule,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  // Calendar
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        children: [
                          TableCalendar(
                            firstDay: DateTime.now().subtract(Duration(days: 365)),
                            lastDay: DateTime.now().add(Duration(days: 365)),
                            focusedDay: _focusedDay,
                            calendarFormat: _calendarFormat,
                            selectedDayPredicate: (day) {
                              return isSameDay(_selectedDay, day);
                            },
                            onDaySelected: (selectedDay, focusedDay) {
                              setState(() {
                                _selectedDay = selectedDay;
                                _focusedDay = focusedDay;
                              });
                            },
                            onFormatChanged: (format) {
                              setState(() {
                                _calendarFormat = format;
                              });
                            },
                            onPageChanged: (focusedDay) {
                              setState(() {
                                _focusedDay = focusedDay;
                              });
                            },
                            eventLoader: (day) {
                              final dateKey = DateTime(day.year, day.month, day.day);
                              return _events[dateKey]?.map((e) => e['title']).toList() ?? [];
                            },
                            calendarStyle: CalendarStyle(
                              selectedDecoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              todayDecoration: BoxDecoration(
                                color: AppColors.primaryVariant,
                                shape: BoxShape.circle,
                              ),
                              markerDecoration: BoxDecoration(
                                color: Colors.blue,
                                shape: BoxShape.circle,
                              ),
                            ),
                            headerStyle: HeaderStyle(
                              formatButtonVisible: true,
                              titleCentered: true,
                            ),
                          ),
                          SizedBox(height: 16),
                          if (_selectedDay != null)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  DateFormat('EEEE, MMMM d, yyyy').format(_selectedDay!),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () => _blockDate(_selectedDay!),
                                  icon: Icon(Icons.block, size: 16),
                                  label: Text('Block Date'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  
                  SizedBox(height: 16),
                  
                  // Events for selected day
                  if (_selectedDay != null && _getEventsForDay(_selectedDay!).isNotEmpty)
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bookings for ${DateFormat('MMM d').format(_selectedDay!)}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.onBackground,
                              ),
                            ),
                            SizedBox(height: 12),
                            ..._getEventsForDay(_selectedDay!),
                          ],
                        ),
                      ),
                    ),
                  
                  SizedBox(height: 16),
                  
                  // Working Hours
                  _buildWorkingHoursEditor(),
                  
                  SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  @override
  void dispose() {
    // Dispose all controllers
    _startTimeControllers.forEach((_, controller) => controller.dispose());
    _endTimeControllers.forEach((_, controller) => controller.dispose());
    super.dispose();
  }
}