import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/utils/colors.dart';

class AutoMigrationScreen extends StatefulWidget {
  const AutoMigrationScreen({Key? key}) : super(key: key);

  @override
  _AutoMigrationScreenState createState() => _AutoMigrationScreenState();
}

class _AutoMigrationScreenState extends State<AutoMigrationScreen> {
  bool _isMigrating = true;
  String _statusMessage = 'Starting migration...';
  int _currentStep = 0;
  int _totalSteps = 3;
  List<String> _categoriesBeingProcessed = [];
  List<String> _completedCategories = [];

  // Define the 14 categories with their EXACT Firestore document IDs
  final Map<String, Map<String, dynamic>> _categories = {
    'ac_repair': {
      'displayName': 'AC Repair',
      'icon': '❄️',
      'description': 'Air conditioner maintenance and repair services',
      'sortOrder': 1,
    },
    'baby_sitter': {
      'displayName': 'Baby Sitter',
      'icon': '👶',
      'description': 'Child care and babysitting services',
      'sortOrder': 12,
    },
    'beauty': {
      'displayName': 'Beauty',
      'icon': '💄',
      'description': 'Beauty and grooming services',
      'sortOrder': 8,
    },
    'carpentary': {
      'displayName': 'Carpentary',
      'icon': '🪚',
      'description': 'Woodworking and furniture repair',
      'sortOrder': 5,
    },
    'cleaning': {
      'displayName': 'Cleaning',
      'icon': '🧹',
      'description': 'Home and office cleaning services',
      'sortOrder': 4,
    },
    'electrician': {
      'displayName': 'Electrician',
      'icon': '💡',
      'description': 'Electrical wiring and repair services',
      'sortOrder': 2,
    },
    'gardening': {
      'displayName': 'Gardening',
      'icon': '🌿',
      'description': 'Garden maintenance and landscaping',
      'sortOrder': 9,
    },
    'moving': {
      'displayName': 'Moving',
      'icon': '🚚',
      'description': 'Packing and relocation services',
      'sortOrder': 11,
    },
    'painting': {
      'displayName': 'Painting',
      'icon': '🎨',
      'description': 'Interior and exterior painting',
      'sortOrder': 6,
    },
    'pest_control': {
      'displayName': 'Pest Control',
      'icon': '🐛',
      'description': 'Pest extermination and control',
      'sortOrder': 10,
    },
    'plumbing': {
      'displayName': 'Plumbing',
      'icon': '🚰',
      'description': 'Pipe repair and plumbing services',
      'sortOrder': 3,
    },
    'quran_teacher': {
      'displayName': 'Quran Teacher',
      'icon': '📖',
      'description': 'Quran teaching and Islamic studies',
      'sortOrder': 14,
    },
    'tailoring': {
      'displayName': 'Tailoring',
      'icon': '🧵',
      'description': 'Clothing alteration and stitching',
      'sortOrder': 7,
    },
    'tutor': {
      'displayName': 'Tutor',
      'icon': '📚',
      'description': 'Academic tutoring and coaching',
      'sortOrder': 13,
    },
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runMigration();
    });
  }

  Future<void> _runMigration() async {
    try {
      setState(() {
        _currentStep = 1;
        _statusMessage = 'Step 1/3: Deleting all categories...';
      });

      await _deleteAllCategories();
      
      setState(() {
        _currentStep = 2;
        _statusMessage = 'Step 2/3: Creating 14 new categories...';
        _categoriesBeingProcessed = _categories.keys
            .map((key) => _categories[key]!['displayName'] as String)
            .toList();
      });

      // Create all 14 categories using their names as document IDs
      int index = 0;
      for (var categoryId in _categories.keys) {
        final categoryData = _categories[categoryId]!;
        final displayName = categoryData['displayName'] as String;
        
        await Future.delayed(Duration(milliseconds: 100));
        
        if (mounted) {
          setState(() {
            _completedCategories.add(displayName);
          });
        }
        
        await _createCategory(categoryId, categoryData);
        index++;
      }

      setState(() {
        _currentStep = 3;
        _isMigrating = false;
        _statusMessage = '✅ Migration completed!\n\n'
            'Successfully created 14 categories with proper IDs:\n'
            '• ac_repair (AC Repair)\n'
            '• baby_sitter (Baby Sitter)\n'
            '• beauty (Beauty)\n'
            '• carpentary (Carpentary)\n'
            '• cleaning (Cleaning)\n'
            '• electrician (Electrician)\n'
            '• gardening (Gardening)\n'
            '• moving (Moving)\n'
            '• painting (Painting)\n'
            '• pest_control (Pest Control)\n'
            '• plumbing (Plumbing)\n'
            '• quran_teacher (Quran Teacher)\n'
            '• tailoring (Tailoring)\n'
            '• tutor (Tutor)\n\n'
            'Categories are now ready for service indexing.\n'
            'Closing in 5 seconds...';
      });
      
      Future.delayed(Duration(seconds: 5), () {
        if (mounted) Navigator.pop(context);
      });
      
    } catch (e) {
      setState(() {
        _isMigrating = false;
        _statusMessage = '❌ Migration failed!\n\nError: $e\n\nClosing in 10 seconds...';
      });
      
      Future.delayed(Duration(seconds: 10), () {
        if (mounted) Navigator.pop(context);
      });
    }
  }

  Future<void> _deleteAllCategories() async {
    try {
      final firestore = FirebaseFirestore.instance;
      final categoriesSnapshot = await firestore.collection('categories').get();
      
      print('📊 Found ${categoriesSnapshot.docs.length} categories to delete');
      
      // Delete all categories
      for (var doc in categoriesSnapshot.docs) {
        await doc.reference.delete();
      }
      
      print('✅ All categories deleted');
    } catch (e) {
      print('❌ Error deleting categories: $e');
      rethrow;
    }
  }

  Future<void> _createCategory(String categoryId, Map<String, dynamic> data) async {
    try {
      final firestore = FirebaseFirestore.instance;
      
      // Use the category name as the document ID
      await firestore.collection('categories').doc(categoryId).set({
        'name': categoryId,  // This will be 'ac_repair', 'baby_sitter', etc.
        'displayName': data['displayName'],
        'providerIds': [],
        'serviceIds': [],
        'providerCount': 0,
        'icon': data['icon'],
        'isActive': true,
        'description': data['description'],
        'sortOrder': data['sortOrder'],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      print('✅ Created category: $categoryId (${data['displayName']})');
    } catch (e) {
      print('❌ Error creating category $categoryId: $e');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.build_circle,
                size: 80,
                color: AppColors.primary,
              ),
              
              SizedBox(height: 30),
              
              Text(
                'Database Reset',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onBackground,
                ),
              ),
              
              SizedBox(height: 10),
              
              Text(
                'Resetting categories to clean state',
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.secondary,
                ),
                textAlign: TextAlign.center,
              ),
              
              SizedBox(height: 40),
              
              if (_categoriesBeingProcessed.isNotEmpty)
                Container(
                  margin: EdgeInsets.symmetric(vertical: 20),
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color.fromARGB(255, 26, 25, 25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Creating categories:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[700],
                        ),
                      ),
                      SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: _categoriesBeingProcessed.map((category) {
                          final isCompleted = _completedCategories.contains(category);
                          return Chip(
                            label: Text(category),
                            backgroundColor: isCompleted ? Colors.green[100] : Colors.blue[100],
                            side: BorderSide(
                              color: isCompleted ? Colors.green : Colors.blue,
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              
              SizedBox(height: 20),
              
              if (_isMigrating)
                Column(
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                      strokeWidth: 4,
                    ),
                    SizedBox(height: 20),
                    Text(
                      'Processing...',
                      style: TextStyle(
                        color: AppColors.secondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                )
              else
                Icon(
                  _statusMessage.contains('✅') ? Icons.check_circle : Icons.error,
                  size: 60,
                  color: _statusMessage.contains('✅') ? Colors.green : Colors.red,
                ),
              
              SizedBox(height: 40),
              
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _statusMessage.contains('✅') 
                      ? Colors.green[50]
                      : _statusMessage.contains('❌')
                          ? Colors.red[50]
                          : Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _statusMessage.contains('✅')
                        ? Colors.green
                        : _statusMessage.contains('❌')
                            ? Colors.red
                            : Colors.blue,
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    if (_currentStep > 0)
                      Text(
                        'Step $_currentStep/$_totalSteps',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _statusMessage.contains('✅')
                              ? Colors.green[800]
                              : _statusMessage.contains('❌')
                                  ? Colors.red[800]
                                  : Colors.blue[800],
                        ),
                      ),
                    SizedBox(height: 8),
                    Text(
                      _statusMessage,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey[800],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              
              SizedBox(height: 30),
              
              if (_isMigrating)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_totalSteps, (index) {
                    return Container(
                      width: 30,
                      height: 30,
                      margin: EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: index < _currentStep
                            ? AppColors.primary
                            : Colors.grey[300],
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: index < _currentStep
                                ? Colors.white
                                : Colors.grey[600],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              
              SizedBox(height: 40),
              
              if (!_isMigrating)
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                  ),
                  child: Text('Close Screen'),
                ),
              
              Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Text(
                      'Do not close the app during reset',
                      style: TextStyle(
                        color: Colors.orange[700],
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}