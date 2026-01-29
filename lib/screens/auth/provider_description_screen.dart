import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/screens/provider/provider_dashboard.dart';
import 'package:service_sphere/services/service_manager.dart';
import '../../utils/colors.dart';
import 'package:service_sphere/utils/category_constants.dart';

class ProviderDescriptionScreen extends StatefulWidget {
  final String userId;
  
  const ProviderDescriptionScreen({super.key, required this.userId});

  @override
  _ProviderDescriptionScreenState createState() => _ProviderDescriptionScreenState();
}

class _ProviderDescriptionScreenState extends State<ProviderDescriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Service Details Controllers
  final _serviceTitleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  
  // Service fields
  String _selectedCategory = '';
  String _selectedUnit = 'per hour';
  String _experienceLevel = 'Beginner (0-2 years)';
  
  bool _isLoading = false;
  List<String> _categoryList = [];
  
  final List<String> _unitOptions = ['per hour', 'per job', 'per item', 'per day', 'per month'];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _serviceTitleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  // Helper method to get icon for category
  String _getCategoryIcon(String categoryName) {
    return CategoryConstants.getIcon(categoryName);
  }

  Future<void> _loadCategories() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('categories')
          .orderBy('name')
          .get();
      
      if (snapshot.docs.isNotEmpty) {
        final categories = <String>{};
        for (var doc in snapshot.docs) {
          final data = doc.data();
          final name = data['name']?.toString();
          if (name != null && name.isNotEmpty) {
            categories.add(name);
          }
        }
        
        setState(() {
          _categoryList = categories.toList()..sort();
          if (_categoryList.isNotEmpty) {
            _selectedCategory = _categoryList.first;
          }
        });
      } else {
        // Create default categories if none exist
        await _createDefaultCategories();
        await _loadCategories();
      }
    } catch (e) {
      print('Error loading categories: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading categories: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _createDefaultCategories() async {
    final defaultCategories = [
      'Electrician',
      'Plumber',
      'Carpenter',
      'Painter',
      'Cleaner',
      'Cook',
      'Driver',
      'Gardener',
      'Tailor',
      'AC Repair',
      'Welder',
      'Mason',
      'Mechanic',
      'Beautician',
      'Tutor',
    ];

    for (var category in defaultCategories) {
      try {
        await FirebaseFirestore.instance.collection('categories').add({
          'name': category,
          'createdAt': FieldValue.serverTimestamp(),
          'providerIds': [],
        });
      } catch (e) {
        print('Error creating category $category: $e');
      }
    }
  }

  Future<void> _checkOneServicePerCategory() async {
    // Check if provider already has a service in this category
    try {
      final existingServices = await FirebaseFirestore.instance
          .collection('services')
          .where('providerId', isEqualTo: widget.userId)
          .where('category', isEqualTo: _selectedCategory)
          .limit(1)
          .get();

      if (existingServices.docs.isNotEmpty) {
        if (!mounted) return;
        throw Exception('You can only have one service per category. Please update your existing service or choose a different category.');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _saveService() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCategory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select a service category'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      print('🔄 ProviderDescriptionScreen: Using ServiceManager to create service...');
      
      final serviceManager = ServiceManager();
      
      await serviceManager.createService(
        providerId: widget.userId,
        title: _serviceTitleController.text.trim(),
        category: _selectedCategory,
        description: _descriptionController.text.trim(),
        price: int.parse(_priceController.text),
        unit: _selectedUnit,
        isActive: true,
      );

      print('✅ ProviderDescriptionScreen: Service created successfully!');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Service added successfully! Welcome to Service Sphere!'),
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 2),
        ),
      );

      // Small delay to ensure user sees the success message
      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      // Navigate to provider dashboard
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const ProviderDashboard()),
        (route) => false,
      );

    } catch (e, st) {
      print('❌ ProviderDescriptionScreen: Error saving service: $e\n$st');
      if (!mounted) return;
      
      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _skipServiceForNow() async {
    // Skip service creation and go to provider dashboard
    try {
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const ProviderDashboard()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Add Your First Service'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 20),
                Text(
                  'Service Details',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onBackground,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Step 3 of 3: Add your first service. You can add more later!',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onBackground.withOpacity(0.6),
                  ),
                ),
                SizedBox(height: 24),

                // Service Title
                TextFormField(
                  controller: _serviceTitleController,
                  decoration: InputDecoration(
                    labelText: 'Service Title *',
                    hintText: 'e.g., Home Electrical Wiring',
                    prefixIcon: Icon(Icons.build),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a service title';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 16),

                // Service Category
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Service Category *',
                          style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.onBackground),
                        ),
                        SizedBox(height: 8),
                        if (_categoryList.isEmpty)
                          CircularProgressIndicator()
                        else
                          DropdownButtonFormField<String>(
                            value: _selectedCategory,
                            items: _categoryList.map((String value) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(value),
                              );
                            }).toList(),
                            onChanged: (newValue) {
                              setState(() {
                                _selectedCategory = newValue!;
                              });
                            },
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please select a category';
                              }
                              return null;
                            },
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 16),

                // Price
                TextFormField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Price (PKR) *',
                    hintText: 'e.g., 1500',
                    prefixIcon: Icon(Icons.attach_money),
                    prefixText: 'Rs ',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your price';
                    }
                    if (int.tryParse(value) == null) {
                      return 'Please enter a valid number';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 16),

                // Price Unit
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Price Unit *',
                          style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.onBackground),
                        ),
                        SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _selectedUnit,
                          items: _unitOptions.map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            );
                          }).toList(),
                          onChanged: (newValue) {
                            setState(() {
                              _selectedUnit = newValue!;
                            });
                          },
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 16),

                // Experience Level
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Experience Level *',
                          style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.onBackground),
                        ),
                        SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _experienceLevel,
                          items: [
                            'Beginner (0-2 years)',
                            'Intermediate (2-5 years)',
                            'Expert (5+ years)',
                          ].map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(value),
                            );
                          }).toList(),
                          onChanged: (newValue) {
                            setState(() {
                              _experienceLevel = newValue!;
                            });
                          },
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 16),

                // Service Description
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Service Description *',
                    hintText: 'Describe what this service includes...',
                    prefixIcon: Icon(Icons.description),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a service description';
                    }
                    if (value.length < 10) {
                      return 'Description should be at least 10 characters';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 24),

                // Save Button
                ElevatedButton(
                  onPressed: _isLoading ? null : _saveService,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(AppColors.onPrimary),
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'Save Service & Complete Registration',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onPrimary,
                          ),
                        ),
                ),

                SizedBox(height: 12),

                // Skip Button
                TextButton(
                  onPressed: _isLoading ? null : _skipServiceForNow,
                  child: Text(
                    'Skip for now (add service later)',
                    style: TextStyle(
                      color: AppColors.secondary,
                    ),
                  ),
                ),

                SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
