// lib/screens/provider/provider_portfolio_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:service_sphere/utils/colors.dart';
import 'package:provider/provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/models/user_model.dart';

class ProviderPortfolioScreen extends StatefulWidget {
  const ProviderPortfolioScreen({Key? key}) : super(key: key);

  @override
  _ProviderPortfolioScreenState createState() => _ProviderPortfolioScreenState();
}

class _ProviderPortfolioScreenState extends State<ProviderPortfolioScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _imagePicker = ImagePicker();
  
  List<Map<String, dynamic>> _portfolioItems = [];
  bool _isLoading = false; // Initialized by provider data
  bool _isUploading = false;
  
  // Filter variables
  String _selectedFilter = 'all'; // all, before, after, work_in_progress
  final List<String> _filters = ['all', 'before', 'after', 'work_in_progress'];

  @override
  void initState() {
    super.initState();
    _loadPortfolio();
  }

  void _loadPortfolio() {
    final userProvider = context.read<UserProvider>();
    final user = userProvider.currentUser;
    
    if (user != null && user.portfolio != null) {
      setState(() {
        _portfolioItems = List<Map<String, dynamic>>.from(user.portfolio!);
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        await _uploadPortfolioImage(File(pickedFile.path));
      }
    } catch (e) {
      print('Error picking image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to pick image: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _uploadPortfolioImage(File imageFile) async {
    if (_auth.currentUser == null) return;

    setState(() => _isUploading = true);

    try {
      // Show dialog to add description and category
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => _AddPortfolioDialog(),
      );

      if (result == null) {
        setState(() => _isUploading = false);
        return;
      }

      // Upload image to Firebase Storage
      final fileName = 'portfolio_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('providers/${_auth.currentUser!.uid}/portfolio/$fileName');
      await ref.putFile(imageFile);
      final imageUrl = await ref.getDownloadURL();

      // Create portfolio item
      final newItem = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'imageUrl': imageUrl,
        'title': result['title'] ?? '',
        'description': result['description'] ?? '',
        'category': result['category'] ?? 'other',
        'date': DateTime.now().toIso8601String(),
        'beforeAfter': result['beforeAfter'] ?? 'work_in_progress',
      };

      // Update UserProvider
      final userProvider = context.read<UserProvider>();
      final currentUser = userProvider.currentUser;
      
      if (currentUser != null) {
        final currentPortfolio = List<Map<String, dynamic>>.from(currentUser.portfolio ?? []);
        currentPortfolio.insert(0, newItem);
        
        final updatedUser = currentUser.copyWith(portfolio: currentPortfolio);
        await userProvider.updateUser(updatedUser);
        
        // Update local state
        setState(() {
          _portfolioItems = currentPortfolio;
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Portfolio image added successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error uploading portfolio image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to upload image: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _deletePortfolioItem(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Portfolio Item'),
        content: Text('Are you sure you want to delete this portfolio item?'),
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
      final itemToDelete = _portfolioItems[index];
      
      // Update UserProvider
      final userProvider = context.read<UserProvider>();
      final currentUser = userProvider.currentUser;
      
      if (currentUser != null) {
        final updatedPortfolio = List<Map<String, dynamic>>.from(_portfolioItems);
        updatedPortfolio.removeAt(index);
        
        final updatedUser = currentUser.copyWith(portfolio: updatedPortfolio);
        await userProvider.updateUser(updatedUser);

        // Update local state
        setState(() {
          _portfolioItems = updatedPortfolio;
        });
      }

      // Delete image from storage if it exists
      if (itemToDelete['imageUrl'] != null) {
        try {
          final ref = _storage.refFromURL(itemToDelete['imageUrl']);
          await ref.delete();
        } catch (e) {
          print('Error deleting storage file: $e');
          // Continue even if storage delete fails
        }
      }

      // Update local state
      setState(() {
        _portfolioItems.removeAt(index);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Portfolio item deleted'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error deleting portfolio item: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete item: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  List<Map<String, dynamic>> _getFilteredPortfolio() {
    if (_selectedFilter == 'all') return _portfolioItems;
    
    return _portfolioItems
        .where((item) => item['beforeAfter'] == _selectedFilter)
        .toList();
  }

  String _getCategoryLabel(String category) {
    switch (category) {
      case 'before': return 'Before';
      case 'after': return 'After';
      case 'work_in_progress': return 'Work in Progress';
      default: return 'Other';
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'before': return Colors.blue;
      case 'after': return Colors.green;
      case 'work_in_progress': return Colors.orange;
      default: return AppColors.primary;
    }
  }

  Widget _buildPortfolioGrid() {
    final filteredItems = _getFilteredPortfolio();
    
    if (filteredItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_library, size: 64, color: AppColors.secondary),
            SizedBox(height: 16),
            Text(
              _selectedFilter == 'all'
                  ? 'No portfolio items yet'
                  : 'No ${_selectedFilter.replaceAll('_', ' ')} items',
              style: TextStyle(
                fontSize: 18,
                color: AppColors.onBackground,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Add your first portfolio item to showcase your work',
              style: TextStyle(color: AppColors.secondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.8,
      ),
      itemCount: filteredItems.length,
      itemBuilder: (context, index) {
        final item = filteredItems[index];
        return _buildPortfolioItem(item, index);
      },
    );
  }

  Widget _buildPortfolioItem(Map<String, dynamic> item, int originalIndex) {
    return GestureDetector(
      onTap: () => _showPortfolioDetails(item),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          children: [
            // Image
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: item['imageUrl'] != null
                  ? Image.network(
                      item['imageUrl'],
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: AppColors.surface,
                          child: Center(
                            child: Icon(Icons.broken_image, color: AppColors.secondary),
                          ),
                        );
                      },
                    )
                  : Container(
                      color: AppColors.surface,
                      child: Center(
                        child: Icon(Icons.photo, color: AppColors.secondary),
                      ),
                    ),
            ),
            
            // Category Badge
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getCategoryColor(item['beforeAfter'] ?? 'other'),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _getCategoryLabel(item['beforeAfter'] ?? 'other'),
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            
            // Delete Button
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () => _deletePortfolioItem(originalIndex),
                child: Container(
                  padding: EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.close, size: 16, color: Colors.white),
                ),
              ),
            ),
            
            // Title Overlay
            if (item['title'] != null && item['title'].toString().isNotEmpty)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black.withOpacity(0.8), Colors.transparent],
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(12),
                    ),
                  ),
                  child: Text(
                    item['title'].toString(),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showPortfolioDetails(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Image
              ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                child: item['imageUrl'] != null
                    ? Image.network(
                        item['imageUrl'],
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 300,
                      )
                    : Container(
                        height: 300,
                        color: AppColors.surface,
                        child: Center(
                          child: Icon(Icons.photo, size: 60, color: AppColors.secondary),
                        ),
                      ),
              ),
              
              // Details
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item['title'] != null && item['title'].toString().isNotEmpty)
                      Text(
                        item['title'].toString(),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onBackground,
                        ),
                      ),
                    
                    SizedBox(height: 8),
                    
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getCategoryColor(item['beforeAfter'] ?? 'other'),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _getCategoryLabel(item['beforeAfter'] ?? 'other'),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Spacer(),
                        if (item['date'] != null)
                          Text(
                            DateFormat('MMM d, yyyy').format(DateTime.parse(item['date'])),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.secondary,
                            ),
                          ),
                      ],
                    ),
                    
                    if (item['description'] != null && item['description'].toString().isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: Text(
                          item['description'].toString(),
                          style: TextStyle(
                            color: AppColors.onBackground,
                            fontSize: 14,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Portfolio'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          IconButton(
            icon: Icon(Icons.add_a_photo),
            onPressed: _isUploading ? null : _pickAndUploadImage,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Filter Chips
                Container(
                  padding: EdgeInsets.all(16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filters.map((filter) {
                        return Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              filter == 'all' 
                                  ? 'All' 
                                  : _getCategoryLabel(filter),
                            ),
                            selected: _selectedFilter == filter,
                            onSelected: (selected) {
                              setState(() {
                                _selectedFilter = filter;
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
                ),
                
                // Portfolio Grid
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: _buildPortfolioGrid(),
                  ),
                ),
                
                // Upload Progress
                if (_isUploading)
                  Container(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      children: [
                        LinearProgressIndicator(),
                        SizedBox(height: 8),
                        Text('Uploading portfolio image...'),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

// Dialog for adding portfolio item details
class _AddPortfolioDialog extends StatefulWidget {
  @override
  __AddPortfolioDialogState createState() => __AddPortfolioDialogState();
}

class __AddPortfolioDialogState extends State<_AddPortfolioDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedCategory = 'work_in_progress';
  final List<String> _categories = ['before', 'after', 'work_in_progress', 'other'];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add Portfolio Item'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Title (Optional)',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              decoration: InputDecoration(
                labelText: 'Description (Optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: _categories.map((category) {
                String label;
                switch (category) {
                  case 'before': label = 'Before'; break;
                  case 'after': label = 'After'; break;
                  case 'work_in_progress': label = 'Work in Progress'; break;
                  default: label = 'Other';
                }
                return DropdownMenuItem(
                  value: category,
                  child: Text(label),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value!;
                });
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, {
              'title': _titleController.text,
              'description': _descriptionController.text,
              'category': _selectedCategory,
              'beforeAfter': _selectedCategory,
            });
          },
          child: Text('Add'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}