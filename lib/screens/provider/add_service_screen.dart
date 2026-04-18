import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/models/service_model.dart';
import 'package:service_sphere/providers/provider_provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/screens/provider/service_management_screen.dart';
import 'package:service_sphere/services/service_manager.dart';
import 'package:service_sphere/services/storage_service.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/utils/category_constants.dart';

class AddServiceScreen extends StatefulWidget {
  final ServiceModel? service;

  const AddServiceScreen({Key? key, this.service}) : super(key: key);

  @override
  _AddServiceScreenState createState() => _AddServiceScreenState();
}

class _AddServiceScreenState extends State<AddServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _categoryController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _durationController = TextEditingController();
  final _minPriceController = TextEditingController();
  final _maxPriceController = TextEditingController();
  final _tagController = TextEditingController();

  late final List<String> _categories = CategoryConstants.allCategories;

  String _selectedCategory = '';
  String _selectedUnit = 'per hour';
  List<String> _selectedTags = [];
  List<String> _images = [];
  bool _isActive = true;
  bool _isLoading = false;
  bool _isUploadingImage = false;

  final List<String> _unitOptions = ['per hour', 'per job', 'per item', 'per day', 'per month'];

  @override
  void initState() {
    super.initState();
    if (widget.service != null) {
      _loadServiceData();
    }
  }

  void _loadServiceData() {
    final service = widget.service!;
    _titleController.text = service.title;
    _categoryController.text = service.category;
    _descriptionController.text = service.description;
    _priceController.text = service.price.toString();
    _durationController.text = service.duration?.toString() ?? '';
    _minPriceController.text = service.minPrice?.toString() ?? '';
    _maxPriceController.text = service.maxPrice?.toString() ?? '';
    _selectedCategory = service.category;
    _selectedUnit = service.unit ?? 'per hour';
    _selectedTags = service.tags ?? [];
    _images = service.images ?? [];
    _isActive = service.isActive;
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      print('[AddService] Image selected: ${pickedFile.name}');
      setState(() => _isUploadingImage = true);
      
      try {
        final storageService = StorageService();
        print('[AddService] Starting upload...');
        final imageUrl = await storageService.uploadServiceImageFromXFile(pickedFile).timeout(
          Duration(seconds: 120), // Increased from 60 to 120 seconds for larger files
          onTimeout: () {
            print('[AddService] Upload timed out after 120 seconds');
            throw TimeoutException('Image upload timed out. Please try a smaller image or check your internet connection.');
          },
        );
        
        print('[AddService] Image uploaded successfully: $imageUrl');
        
        setState(() {
          _images.add(imageUrl);
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Image added successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } on TimeoutException catch (e) {
        print('[AddService] Timeout error: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? 'Upload timed out'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );
      } catch (e) {
        print('[AddService] Error uploading image: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );
      } finally {
        setState(() => _isUploadingImage = false);
      }
    }
  }

  // Helper method to get icon for category
  String _getCategoryIcon(String categoryName) {
    return CategoryConstants.getIcon(categoryName);
  }

  Future<void> _saveService() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedCategory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select a category'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final userId = userProvider.currentUser!.id;
      
      print('🔄 AddServiceScreen: Using ServiceManager to ${widget.service == null ? 'create' : 'update'} service...');
      
      final serviceManager = ServiceManager();
      
      if (widget.service == null) {
        // Creating new service
        await serviceManager.createService(
          providerId: userId,
          title: _titleController.text.trim(),
          category: _selectedCategory,
          description: _descriptionController.text.trim(),
          price: int.parse(_priceController.text),
          unit: _selectedUnit,
          images: _images.isNotEmpty ? _images : null,
          tags: _selectedTags.isNotEmpty ? _selectedTags : null,
          duration: _durationController.text.isNotEmpty 
              ? int.parse(_durationController.text) 
              : null,
          minPrice: _minPriceController.text.isNotEmpty 
              ? int.parse(_minPriceController.text) 
              : null,
          maxPrice: _maxPriceController.text.isNotEmpty 
              ? int.parse(_maxPriceController.text) 
              : null,
        );
        print('✅ AddServiceScreen: New service created successfully!');
      } else {
        // Updating existing service
        await serviceManager.updateService(
          serviceId: widget.service!.id,
          providerId: userId,
          title: _titleController.text.trim(),
          category: _selectedCategory,
          description: _descriptionController.text.trim(),
          price: int.parse(_priceController.text),
          unit: _selectedUnit,
          images: _images.isNotEmpty ? _images : null,
          tags: _selectedTags.isNotEmpty ? _selectedTags : null,
          duration: _durationController.text.isNotEmpty 
              ? int.parse(_durationController.text) 
              : null,
          minPrice: _minPriceController.text.isNotEmpty 
              ? int.parse(_minPriceController.text) 
              : null,
          maxPrice: _maxPriceController.text.isNotEmpty 
              ? int.parse(_maxPriceController.text) 
              : null,
          isActive: _isActive,
        );
        print('✅ AddServiceScreen: Service updated successfully!');
      }

      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.service == null 
              ? 'Service added successfully!' 
              : 'Service updated successfully!'),
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 2),
        ),
      );
      
      // Navigate to ServiceManagementScreen
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => ServiceManagementScreen(),
        ),
        (route) => route.isFirst,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      
      print('❌ AddServiceScreen: Error saving service: $e');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _removeImage(int index) {
    setState(() {
      _images.removeAt(index);
    });
  }

  void _addTag() {
    if (_tagController.text.trim().isNotEmpty) {
      setState(() {
        _selectedTags.add(_tagController.text.trim());
        _tagController.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.service == null ? 'Add Service' : 'Edit Service'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          if (widget.service != null)
            IconButton(
              icon: Icon(_isActive ? Icons.toggle_on : Icons.toggle_off),
              onPressed: () {
                setState(() {
                  _isActive = !_isActive;
                });
              },
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Service Title *',
                        border: OutlineInputBorder(),
                        hintText: 'e.g., Professional AC Repair',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter service title';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),

                    // Category
                    DropdownButtonFormField<String>(
                      value: _selectedCategory.isNotEmpty ? _selectedCategory : null,
                      decoration: InputDecoration(
                        labelText: 'Category *',
                        border: OutlineInputBorder(),
                      ),
                      items: _categories.map((category) {
                        return DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value!;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please select a category';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),

                    // Price
                    TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Price (PKR) *',
                        border: OutlineInputBorder(),
                        hintText: 'e.g., 1500',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter price';
                        }
                        if (int.tryParse(value) == null) {
                          return 'Please enter a valid number';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),

                    // Unit
                    DropdownButtonFormField<String>(
                      value: _selectedUnit,
                      decoration: InputDecoration(
                        labelText: 'Price Unit',
                        border: OutlineInputBorder(),
                      ),
                      items: _unitOptions.map((unit) {
                        return DropdownMenuItem<String>(
                          value: unit,
                          child: Text(unit),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedUnit = value!;
                        });
                      },
                    ),
                    SizedBox(height: 16),

                    // Optional: Min/Max Price
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _minPriceController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Min Price (Optional)',
                              border: OutlineInputBorder(),
                              hintText: 'Min',
                            ),
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _maxPriceController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Max Price (Optional)',
                              border: OutlineInputBorder(),
                              hintText: 'Max',
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),

                    // Duration
                    TextFormField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Duration in minutes (Optional)',
                        border: OutlineInputBorder(),
                        hintText: 'e.g., 120',
                      ),
                    ),
                    SizedBox(height: 16),

                    // Description
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Description *',
                        border: OutlineInputBorder(),
                        hintText: 'Describe your service in detail...',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter description';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 16),

                    // Tags
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tags', style: TextStyle(fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            TextFormField(
                              controller: _tagController,
                              decoration: InputDecoration(
                                hintText: 'Add a tag (e.g., emergency, 24/7, certified)',
                                border: OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  icon: Icon(Icons.add),
                                  onPressed: _addTag,
                                ),
                              ),
                              onFieldSubmitted: (_) => _addTag(),
                            ),
                            SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: _selectedTags.map((tag) {
                                return Chip(
                                  label: Text(tag),
                                  onDeleted: () {
                                    setState(() {
                                      _selectedTags.remove(tag);
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 16),

                    // Images
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Service Images', style: TextStyle(fontWeight: FontWeight.bold)),
                                ElevatedButton.icon(
                                  onPressed: _isUploadingImage ? null : _pickImage,
                                  icon: _isUploadingImage
                                      ? SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(
                                              AppColors.onPrimary,
                                            ),
                                          ),
                                        )
                                      : Icon(Icons.add_photo_alternate),
                                  label: Text(_isUploadingImage ? 'Uploading...' : 'Add Image'),
                                ),
                              ],
                            ),
                            SizedBox(height: 12),
                            if (_images.isEmpty)
                              Container(
                                padding: EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Column(
                                  children: [
                                    Icon(Icons.photo_library, size: 40, color: Colors.grey),
                                    SizedBox(height: 8),
                                    Text('No images added'),
                                    Text('Add images to showcase your work', style: TextStyle(fontSize: 12)),
                                  ],
                                ),
                              )
                            else
                              GridView.builder(
                                shrinkWrap: true,
                                physics: NeverScrollableScrollPhysics(),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                ),
                                itemCount: _images.length,
                                itemBuilder: (context, index) {
                                  return Stack(
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(8),
                                          color: Colors.grey.shade200,
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(8),
                                          child: Image.network(
                                            _images[index],
                                            fit: BoxFit.cover,
                                            loadingBuilder: (context, child, loadingProgress) {
                                              if (loadingProgress == null) return child;
                                              return Center(
                                                child: CircularProgressIndicator(
                                                  value: loadingProgress.expectedTotalBytes != null
                                                      ? loadingProgress.cumulativeBytesLoaded /
                                                          loadingProgress.expectedTotalBytes!
                                                      : null,
                                                ),
                                              );
                                            },
                                            errorBuilder: (context, error, stackTrace) {
                                              return Container(
                                                color: Colors.grey.shade300,
                                                child: Column(
                                                  mainAxisAlignment: MainAxisAlignment.center,
                                                  children: [
                                                    Icon(Icons.broken_image, color: Colors.red, size: 24),
                                                    SizedBox(height: 4),
                                                    Text(
                                                      'Error',
                                                      style: TextStyle(fontSize: 10, color: Colors.red),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 4,
                                        right: 4,
                                        child: GestureDetector(
                                          onTap: () => _removeImage(index),
                                          child: CircleAvatar(
                                            radius: 12,
                                            backgroundColor: Colors.red,
                                            child: Icon(Icons.close, size: 12, color: Colors.white),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 24),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveService,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                        ),
                        child: _isLoading
                            ? CircularProgressIndicator(color: AppColors.onPrimary)
                            : Text(widget.service == null ? 'Add Service' : 'Update Service'),
                      ),
                    ),
                    SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    _tagController.dispose();
    super.dispose();
  }
}
