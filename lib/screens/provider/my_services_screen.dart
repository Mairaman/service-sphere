// lib/screens/provider/my_services_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../utils/colors.dart';
import '../../utils/validators.dart';
import '../../services/firestore_paths.dart';

class MyServicesScreen extends StatefulWidget {
  const MyServicesScreen({Key? key}) : super(key: key);

  @override
  _MyServicesScreenState createState() => _MyServicesScreenState();
}

class _MyServicesScreenState extends State<MyServicesScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _imagePicker = ImagePicker();

  List<Map<String, dynamic>> _services = [];
  List<Map<String, dynamic>> _availableCategories = [];
  bool _isLoading = true;
  bool _isAddingService = false;
  bool _isEditing = false;
  int? _editingIndex;

  // Form controllers
  final TextEditingController _serviceNameController = TextEditingController();
  final TextEditingController _serviceDescriptionController = TextEditingController();
  final TextEditingController _hourlyRateController = TextEditingController();
  final TextEditingController _experienceController = TextEditingController();
  File? _serviceImage;
  String? _selectedCategory;
  List<String> _selectedSkills = [];

  @override
  void initState() {
    super.initState();
    _loadServices();
    _loadCategories();
  }

  Future<void> _loadServices() async {
    if (_auth.currentUser == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final providerDoc = await _firestore
          .collection(FirestorePaths.providers)
          .doc(_auth.currentUser!.uid)
          .get();

      if (providerDoc.exists) {
        final data = providerDoc.data() as Map<String, dynamic>;
        
        // Convert provider's services data to list format
        List<Map<String, dynamic>> services = [];
        
        // Main service
        if (data['profession'] != null) {
          services.add({
            'name': data['profession'],
            'description': data['serviceDescription'] ?? '',
            'hourlyRate': data['hourlyRate'] ?? 500,
            'experience': data['experience'] ?? 'Not specified',
            'skills': List<String>.from(data['skills'] ?? []),
            'isActive': data['isAvailable'] ?? true,
            'category': data['profession'],
            'image': data['profilePicture'],
          });
        }

        // Additional services (if stored separately)
        if (data['services'] != null) {
          final additionalServices = List<Map<String, dynamic>>.from(data['services'] ?? []);
          services.addAll(additionalServices);
        }

        setState(() {
          _services = services;
        });
      }
    } catch (e) {
      print('Error loading services: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadCategories() async {
    try {
      final snapshot = await _firestore
          .collection('categories')
          .orderBy('name')
          .get();

      setState(() {
        _availableCategories = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'name': data['name'],
            'icon': data['icon'] ?? '🔧',
          };
        }).toList();
      });
    } catch (e) {
      print('Error loading categories: $e');
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _serviceImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      print('Error picking image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to pick image'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _saveService() async {
    if (_serviceNameController.text.isEmpty || _selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please fill all required fields'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isAddingService = true;
    });

    try {
      final newService = {
        'name': _serviceNameController.text.trim(),
        'description': _serviceDescriptionController.text.trim(),
        'hourlyRate': int.tryParse(_hourlyRateController.text) ?? 500,
        'experience': _experienceController.text.trim(),
        'skills': _selectedSkills,
        'category': _selectedCategory,
        'isActive': true,
        'createdAt': DateTime.now().toIso8601String(),
      };

      if (_isEditing && _editingIndex != null) {
        // Update existing service
        _services[_editingIndex!] = newService;
      } else {
        // Add new service
        _services.add(newService);
      }

      // Update provider document with services
      await _firestore
          .collection(FirestorePaths.providers)
          .doc(_auth.currentUser!.uid)
          .update({
            'profession': _selectedCategory,
            'serviceDescription': _serviceDescriptionController.text.trim(),
            'hourlyRate': int.tryParse(_hourlyRateController.text) ?? 500,
            'skills': _selectedSkills,
            'services': _services,
            'updatedAt': DateTime.now().toIso8601String(),
          });

      // Reset form
      _resetForm();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Service updated' : 'Service added'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error saving service: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save service: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      setState(() {
        _isAddingService = false;
        _isEditing = false;
        _editingIndex = null;
      });
    }
  }

  void _editService(int index) {
    final service = _services[index];
    setState(() {
      _isEditing = true;
      _editingIndex = index;
      _serviceNameController.text = service['name'];
      _serviceDescriptionController.text = service['description'] ?? '';
      _hourlyRateController.text = service['hourlyRate'].toString();
      _experienceController.text = service['experience'] ?? '';
      _selectedCategory = service['category'];
      _selectedSkills = List<String>.from(service['skills'] ?? []);
    });
  }

  Future<void> _toggleServiceStatus(int index) async {
    try {
      final updatedServices = List<Map<String, dynamic>>.from(_services);
      updatedServices[index]['isActive'] = !updatedServices[index]['isActive'];

      await _firestore
          .collection(FirestorePaths.providers)
          .doc(_auth.currentUser!.uid)
          .update({
            'services': updatedServices,
            'updatedAt': DateTime.now().toIso8601String(),
          });

      setState(() {
        _services = updatedServices;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            updatedServices[index]['isActive']
                ? 'Service activated'
                : 'Service deactivated',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error toggling service status: $e');
    }
  }

  Future<void> _deleteService(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Service'),
        content: Text('Are you sure you want to delete this service?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final updatedServices = List<Map<String, dynamic>>.from(_services);
      updatedServices.removeAt(index);

      await _firestore
          .collection(FirestorePaths.providers)
          .doc(_auth.currentUser!.uid)
          .update({
            'services': updatedServices,
            'updatedAt': DateTime.now().toIso8601String(),
          });

      setState(() {
        _services = updatedServices;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Service deleted'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error deleting service: $e');
    }
  }

  void _resetForm() {
    _serviceNameController.clear();
    _serviceDescriptionController.clear();
    _hourlyRateController.clear();
    _experienceController.clear();
    _serviceImage = null;
    _selectedCategory = null;
    _selectedSkills = [];
  }

  Widget _buildServiceForm() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEditing ? 'Edit Service' : 'Add New Service',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 16),

            // Service Name
            TextFormField(
              controller: _serviceNameController,
              decoration: InputDecoration(
                labelText: 'Service Name *',
                border: OutlineInputBorder(),
              ),
              validator: (value) => Validators.validateRequired(value, 'Service name'),
            ),
            SizedBox(height: 16),

            // Category Selection
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: InputDecoration(
                labelText: 'Category *',
                border: OutlineInputBorder(),
              ),
              items: _availableCategories.map((category) {
                return DropdownMenuItem<String>(
                  value: category['name'],
                  child: Text(category['name']),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value;
                });
              },
              validator: (value) => value == null ? 'Select a category' : null,
            ),
            SizedBox(height: 16),

            // Hourly Rate
            TextFormField(
              controller: _hourlyRateController,
              decoration: InputDecoration(
                labelText: 'Hourly Rate (PKR)',
                prefixText: 'Rs ',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 16),

            // Experience
            TextFormField(
              controller: _experienceController,
              decoration: InputDecoration(
                labelText: 'Experience',
                hintText: 'e.g., 5 years of experience',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),

            // Description
            TextFormField(
              controller: _serviceDescriptionController,
              decoration: InputDecoration(
                labelText: 'Service Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            SizedBox(height: 16),

            // Skills (optional)
            Text('Skills (Optional)', style: TextStyle(fontWeight: FontWeight.w500)),
            SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                Chip(
                  label: Text('Professional'),
                  onDeleted: () => _selectedSkills.remove('Professional'),
                ),
                Chip(
                  label: Text('Punctual'),
                  onDeleted: () => _selectedSkills.remove('Punctual'),
                ),
                Chip(
                  label: Text('Quality Work'),
                  onDeleted: () => _selectedSkills.remove('Quality Work'),
                ),
              ],
            ),
            SizedBox(height: 16),

            // Image Upload (Optional)
            Text('Service Image (Optional)', style: TextStyle(fontWeight: FontWeight.w500)),
            SizedBox(height: 8),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: _serviceImage != null
                    ? Image.file(_serviceImage!, fit: BoxFit.cover)
                    : Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate, size: 40, color: AppColors.secondary),
                            Text('Tap to add image'),
                          ],
                        ),
                      ),
              ),
            ),
            SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () {
                      _resetForm();
                      setState(() {
                        _isEditing = false;
                        _editingIndex = null;
                      });
                    },
                    child: Text('Cancel'),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isAddingService ? null : _saveService,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    child: _isAddingService
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isEditing ? 'Update' : 'Add Service'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceCard(Map<String, dynamic> service, int index) {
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
                    service['name'],
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                ),
                Chip(
                  label: Text(
                    service['isActive'] ? 'Active' : 'Inactive',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  backgroundColor: service['isActive'] ? Colors.green : Colors.grey,
                ),
              ],
            ),
            SizedBox(height: 8),
            if (service['description'] != null && service['description'].isNotEmpty)
              Text(
                service['description'],
                style: TextStyle(color: AppColors.secondary),
              ),
            SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.attach_money, size: 16, color: AppColors.primary),
                SizedBox(width: 4),
                Text('Rs ${service['hourlyRate']}/hour'),
                SizedBox(width: 16),
                Icon(Icons.work, size: 16, color: AppColors.primary),
                SizedBox(width: 4),
                Text(service['experience'] ?? 'Not specified'),
              ],
            ),
            SizedBox(height: 12),
            if ((service['skills'] as List).isNotEmpty)
              Wrap(
                spacing: 8,
                children: (service['skills'] as List<dynamic>)
                    .take(3)
                    .map((skill) => Chip(
                          label: Text(skill.toString()),
                          backgroundColor: AppColors.primaryVariant,
                        ))
                    .toList(),
              ),
            SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _editService(index),
                    child: Text('Edit'),
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _toggleServiceStatus(index),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: service['isActive'] ? Colors.orange : Colors.green,
                    ),
                    child: Text(
                      service['isActive'] ? 'Deactivate' : 'Activate',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                IconButton(
                  icon: Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteService(index),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'My Services',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onBackground,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          if (_isEditing) {
                            _resetForm();
                            setState(() {
                              _isEditing = false;
                              _editingIndex = null;
                            });
                          } else {
                            // Scroll to form or show form
                          }
                        },
                        icon: Icon(Icons.add),
                        label: Text('Add Service'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),

                  // Service Form (when adding/editing)
                  if (_isEditing || _services.isEmpty) _buildServiceForm(),

                  // Services List
                  if (_services.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!_isEditing && _services.isNotEmpty)
                          Text(
                            'Your Services (${_services.length})',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onBackground,
                            ),
                          ),
                        SizedBox(height: 16),
                        ..._services.asMap().entries.map((entry) {
                          final index = entry.key;
                          final service = entry.value;
                          return _buildServiceCard(service, index);
                        }).toList(),
                      ],
                    )
                  else if (!_isEditing)
                    Card(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Column(
                          children: [
                            Icon(Icons.home_repair_service, size: 60, color: AppColors.secondary),
                            SizedBox(height: 16),
                            Text(
                              'No Services Added',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.onBackground,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Add your first service to start receiving bookings',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.secondary),
                            ),
                            SizedBox(height: 24),
                            ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  _isEditing = true;
                                });
                              },
                              child: Text('Add Your First Service'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  @override
  void dispose() {
    _serviceNameController.dispose();
    _serviceDescriptionController.dispose();
    _hourlyRateController.dispose();
    _experienceController.dispose();
    super.dispose();
  }
}