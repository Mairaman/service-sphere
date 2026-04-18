import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/providers/theme_provider.dart';
import 'package:service_sphere/screens/provider/service_management_screen.dart';
import 'package:service_sphere/services/storage_service.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/widgets/common/loading_indicator.dart';
import 'package:service_sphere/widgets/theme_settings_widget.dart';

class ProviderProfileScreen extends StatefulWidget {
  const ProviderProfileScreen({Key? key}) : super(key: key);

  @override
  _ProviderProfileScreenState createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends State<ProviderProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cnicController = TextEditingController();
  final _professionController = TextEditingController();
  final _addressController = TextEditingController();
  final _bioController = TextEditingController();
  final _hourlyRateController = TextEditingController();

  List<String> _selectedSkills = [];
  List<Map<String, dynamic>> _portfolioItems = [];
  bool _isLoading = false;
  bool _isEditing = false;

  final List<String> _skillOptions = [
    'Electrical',
    'Plumbing',
    'Carpentry',
    'Painting',
    'Cleaning',
    'Cooking',
    'Driving',
    'Gardening',
    'Tailoring',
    'AC Repair',
    'Welding',
    'Masonry',
    'Mechanical',
    'Beauty',
    'Tutoring',
  ];

  @override
  void initState() {
    super.initState();
    _refreshAndLoadUserData();
  }

  Future<void> _refreshAndLoadUserData() async {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    
    // First, refresh user data from Firestore to ensure latest data is loaded
    await userProvider.refreshUserData();
    
    // Then load into text fields
    _loadUserData();
  }

  void _loadUserData() {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final user = userProvider.currentUser;
    
    if (user != null) {
      setState(() {
        _nameController.text = user.fullName;
        _phoneController.text = user.phone;
        _cnicController.text = user.cnic ?? '';
        _addressController.text = user.address ?? '';
        _bioController.text = '';
        _portfolioItems = user.portfolio ?? [];
      });
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final user = userProvider.currentUser!;
      
      // Update user model
      user.fullName = _nameController.text.trim();
      user.phone = _phoneController.text.trim();
      user.cnic = _cnicController.text.trim();
      user.address = _addressController.text.trim();
      user.portfolio = _portfolioItems.isNotEmpty ? _portfolioItems : [];

      // Update in backend - this saves to Firestore
      await userProvider.updateUser(user);

      setState(() {
        _isEditing = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error updating profile: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating profile: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickProfileImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() => _isLoading = true);
      
      try {
        final storageService = StorageService();
        final userProvider = Provider.of<UserProvider>(context, listen: false);
        final user = userProvider.currentUser!;
        
        final imageUrl = await storageService.uploadProfileImage(
          pickedFile.path,
          user.id,
        );
        
        user.profilePicture = imageUrl;
        await userProvider.updateUser(user);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile picture updated')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload image: $e')),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _pickPortfolioImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() => _isLoading = true);
      
      try {
        final storageService = StorageService();
        final userProvider = Provider.of<UserProvider>(context, listen: false);
        final user = userProvider.currentUser!;
        
        print('[Portfolio] Uploading image for user: ${user.id}');
        
        final imageUrl = await storageService.uploadPortfolioImage(
          pickedFile.path,
          user.id,
        );
        
        print('[Portfolio] Image uploaded successfully: $imageUrl');
        
        setState(() {
          _portfolioItems.add({
            'id': DateTime.now().millisecondsSinceEpoch.toString(),
            'providerId': user.id,
            'imageUrl': imageUrl,
            'title': 'New Portfolio Item',
            'description': '',
            'category': 'other',
            'date': DateTime.now().toIso8601String(),
            'beforeAfter': 'work_in_progress',
          });
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Portfolio image added! Click Save to keep it.'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 3),
          ),
        );
      } catch (e) {
        print('[Portfolio] Error uploading image: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload image: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  void _removePortfolioImage(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove Image'),
        content: Text('Are you sure you want to remove this portfolio image?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _portfolioItems.removeAt(index);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Image removed! Click Save to confirm.'),
                  backgroundColor: Colors.orange,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Remove'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    final userProvider = Provider.of<UserProvider>(context);
    final user = userProvider.currentUser;

    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundImage: user?.profilePicture != null
                      ? NetworkImage(user!.profilePicture!)
                      : null,
                  child: user?.profilePicture == null
                      ? Icon(Icons.person, size: 50, color: Colors.white)
                      : null,
                  backgroundColor: AppColors.primary,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: Icon(Icons.camera_alt, color: Colors.white, size: 20),
                      onPressed: _pickProfileImage,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            Text(
              user?.fullName ?? 'Provider',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.star, color: Colors.amber, size: 16),
                SizedBox(width: 4),
                Text(
                  '${user?.rating ?? 0.0}',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(width: 8),
                Text('•'),
                SizedBox(width: 8),
                Text('${user?.totalJobs ?? 0} jobs completed'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicInfo() {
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
                  'Basic Information',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onBackground,
                  ),
                ),
                IconButton(
                  icon: Icon(_isEditing ? Icons.check : Icons.edit),
                  onPressed: () {
                    if (_isEditing) {
                      _updateProfile();
                    } else {
                      setState(() => _isEditing = true);
                    }
                  },
                ),
              ],
            ),
            SizedBox(height: 12),
            if (_isEditing)
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your name';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      decoration: InputDecoration(
                        labelText: 'Phone Number',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter phone number';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 12),
                    TextFormField(
                      controller: _cnicController,
                      decoration: InputDecoration(
                        labelText: 'CNIC',
                        border: OutlineInputBorder(),
                        hintText: 'XXXXX-XXXXXXX-X',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter CNIC';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 12),
                    TextFormField(
                      controller: _professionController,
                      decoration: InputDecoration(
                        labelText: 'Profession',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 12),
                    TextFormField(
                      controller: _addressController,
                      decoration: InputDecoration(
                        labelText: 'Address',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              )
            else
              Column(
                children: [
                  _buildInfoRow('Full Name', _nameController.text),
                  SizedBox(height: 12),
                  _buildInfoRow('Phone Number', _phoneController.text),
                  SizedBox(height: 12),
                  _buildInfoRow('CNIC', _cnicController.text),
                  SizedBox(height: 12),
                  _buildInfoRow('Profession', _professionController.text),
                  SizedBox(height: 12),
                  _buildInfoRow('Address', _addressController.text),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: AppColors.secondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 4),
        Text(
          value.isEmpty ? '-' : value,
          style: TextStyle(
            fontSize: 16,
            color: AppColors.onBackground,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildSkillsSection() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Skills',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _skillOptions.map((skill) {
                final isSelected = _selectedSkills.contains(skill);
                return FilterChip(
                  label: Text(skill),
                  selected: isSelected,
                  onSelected: _isEditing ? (selected) {
                    setState(() {
                      if (selected) {
                        _selectedSkills.add(skill);
                      } else {
                        _selectedSkills.remove(skill);
                      }
                    });
                  } : null,
                  selectedColor: AppColors.primary,
                  checkmarkColor: Colors.white,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHourlyRate() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hourly Rate',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _hourlyRateController,
              decoration: InputDecoration(
                labelText: 'Hourly Rate (PKR)',
                border: OutlineInputBorder(),
                prefixText: 'Rs ',
              ),
              enabled: _isEditing,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBio() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'About Me',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 12),
            TextFormField(
              controller: _bioController,
              decoration: InputDecoration(
                hintText: 'Tell customers about yourself and your services...',
                border: OutlineInputBorder(),
              ),
              enabled: _isEditing,
              maxLines: 4,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPortfolioSection() {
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
                  'Services',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onBackground,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ServiceManagementScreen(),
                      ),
                    );
                  },
                  icon: Icon(Icons.add),
                  label: Text('Manage'),
                ),
              ],
            ),
            SizedBox(height: 12),
            Consumer<UserProvider>(
              builder: (context, userProvider, _) {
                final services = userProvider.currentUser?.services ?? [];
                
                if (services.isEmpty) {
                  return Container(
                    padding: EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.work_outline, size: 40, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('No services added yet'),
                        Text('Add your first service to start getting jobs', style: TextStyle(fontSize: 12)),
                        SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ServiceManagementScreen(),
                              ),
                            );
                          },
                          child: Text('Add Service'),
                        ),
                      ],
                    ),
                  );
                }
                
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: services.map((service) {
                    return Chip(
                      label: Text(service),
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      labelStyle: TextStyle(color: AppColors.primary),
                      onDeleted: null, // Can't delete from here - go to ServiceManagementScreen
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOldPortfolioSection() {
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
                  'Portfolio',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onBackground,
                  ),
                ),
                if (_isEditing)
                  ElevatedButton.icon(
                    onPressed: _pickPortfolioImage,
                    icon: Icon(Icons.add_photo_alternate),
                    label: Text('Add Image'),
                  ),
              ],
            ),
            SizedBox(height: 12),
            if (_portfolioItems.isEmpty)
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
                    Text('No portfolio images'),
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
                itemCount: _portfolioItems.length,
                itemBuilder: (context, index) {
                  final item = _portfolioItems[index];
                  final imageUrl = item['imageUrl'] as String?;
                  return Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey.shade200,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: imageUrl != null
                              ? Image.network(
                                  imageUrl,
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
                                )
                              : Container(
                                  color: Colors.grey.shade300,
                                  child: Center(
                                    child: Icon(Icons.photo, color: Colors.grey),
                                  ),
                                ),
                        ),
                      ),
                      if (_isEditing)
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => _removePortfolioImage(index),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Consumer<UserProvider>(
          builder: (context, userProvider, _) {
            final userName = userProvider.currentUser?.fullName ?? 'Profile';
            return Text(userName);
          },
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          IconButton(
            icon: Icon(Icons.brightness_4),
            onPressed: () {
              final themeProvider = context.read<ThemeProvider>();
              themeProvider.toggleDarkMode();
            },
            tooltip: 'Toggle Dark Mode',
          ),
          IconButton(
            icon: Icon(Icons.work),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ServiceManagementScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: LoadingIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildProfileHeader(),
                  SizedBox(height: 20),
                  _buildBasicInfo(),
                  SizedBox(height: 20),
                  _buildSkillsSection(),
                  SizedBox(height: 20),
                  _buildHourlyRate(),
                  SizedBox(height: 20),
                  _buildBio(),
                  SizedBox(height: 20),
                  _buildPortfolioSection(),
                  SizedBox(height: 20),
                  _buildOldPortfolioSection(),
                  SizedBox(height: 30),
                ],
              ),
            ),
      );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cnicController.dispose();
    _professionController.dispose();
    _addressController.dispose();
    _bioController.dispose();
    _hourlyRateController.dispose();
    super.dispose();
  }
}
