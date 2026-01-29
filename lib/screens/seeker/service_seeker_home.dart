import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:service_sphere/screens/seeker/category_providers_screen.dart';
import 'package:service_sphere/services/firestore_paths.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/language_selector_widget.dart';
import 'booking/booking_confirmation_screen.dart';
import 'service_categories_screen.dart' hide CategoryProvidersScreen;
import 'profile_screen.dart';
import '../../utils/colors.dart';
import 'package:service_sphere/services/location_service.dart';
import 'package:service_sphere/services/provider_service.dart';
import 'package:geolocator/geolocator.dart';
import '../../providers/user_provider.dart';
import '../../models/service_model.dart';
import 'booking/booking_history_screen.dart';
import 'favorites_screen.dart';
import 'package:service_sphere/screens/ai_chatbot_screen.dart';

class ServiceSeekerHome extends StatefulWidget {
  const ServiceSeekerHome({Key? key}) : super(key: key);

  @override
  _ServiceSeekerHomeState createState() => _ServiceSeekerHomeState();
}

class _ServiceSeekerHomeState extends State<ServiceSeekerHome> {
  String _searchQuery = '';
  Position? _currentPosition;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _loadCurrentPosition();
    _getCurrentUserId();
  }

  Future<void> _getCurrentUserId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _currentUserId = user.uid;
      });
    }
  }

  Widget _buildPopularServiceCard(Map<String, dynamic> service, Map<String, dynamic> provider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service Category
            Text(
              service['category'] ?? 'Service',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.secondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            
            // Provider Name
            Text(
              provider['fullName'] ?? provider['name'] ?? 'Provider Name',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            const SizedBox(height: 4),
            
            // Rating and Jobs
            Row(
              children: [
                Icon(Icons.star, size: 16, color: Colors.amber),
                const SizedBox(width: 4),
                Text(
                  '${(provider['rating'] ?? 0.0).toStringAsFixed(1)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onBackground,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '• ${provider['totalJobs'] ?? 0} ${'seeker.jobs_count'.tr()}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Hourly Rate and Book Now Button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'seeker.hourly_rate'.tr(),
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rs ${service['price'] ?? '0'} ${'seeker.per_unit'.tr()}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BookingConfirmationScreen(
                          provider: provider,
                          service: ServiceModel.fromJson({...service, 'id': service['id']}),
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text('seeker.book_now'.tr()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection() {
    if (_currentUserId == null) {
      return const SizedBox();
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUserId)
          .snapshots(),
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return _buildStatsRow(0, 0.0, 0);
        }

        final userData = userSnapshot.data!.data() as Map<String, dynamic>;
        final favorites = (userData['favorites'] as List<dynamic>?)?.length ?? 0;

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('bookings')
              .where('seekerId', isEqualTo: _currentUserId)
              .snapshots(),
          builder: (context, bookingsSnapshot) {
            final bookings = bookingsSnapshot.data?.docs ?? [];
            final totalBookings = bookings.length;
            
            double totalSpent = 0.0;
            for (var doc in bookings) {
              final data = doc.data() as Map<String, dynamic>;
              if (data['status'] == 'completed' && data['totalAmount'] != null) {
                totalSpent += (data['totalAmount'] as num).toDouble();
              }
            }

            return _buildStatsRow(totalBookings, totalSpent, favorites);
          },
        );
      },
    );
  }

  Widget _buildStatsRow(int bookings, double spent, int favorites) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      margin: const EdgeInsets.only(bottom: 24),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BookingHistoryScreen(),
                  ),
                );
              },
              child: _buildStatItem(
                icon: Icons.history,
                value: '$bookings',
                label: 'seeker.bookings'.tr(),
                color: AppColors.primary,
              ),
            ),
            _buildStatItem(
              icon: Icons.attach_money,
              value: 'Rs ${spent.toStringAsFixed(0)}',
              label: 'seeker.spent'.tr(),
              color: Colors.green,
            ),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const FavoritesScreen(),
                  ),
                );
              },
              child: _buildStatItem(
                icon: Icons.favorite,
                value: '$favorites',
                label: 'seeker.favorites'.tr(),
                color: Colors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.onBackground,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: AppColors.secondary,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Enhanced Welcome Section matching Provider Dashboard
              _buildWelcomeHeader(),
              const SizedBox(height: 24),

              // Search Bar
              _buildSearchBar(),
              const SizedBox(height: 24),

              // Categories Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'services.title'.tr(),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => ServiceCategoriesScreen()),
                      );
                    },
                    child: Text(
                      'common.show_all'.tr(),
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Categories - Load from Firestore with limit of 6
              _buildCategoriesGrid(),
              const SizedBox(height: 24),

              // Stats Section
              _buildStatsSection(),

              // Popular Services Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'seeker.popular_services'.tr(),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      // Navigate to all popular services
                    },
                    child: Text(
                      'common.show_all'.tr(),
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Popular Services - Show any 3 services
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection(FirestorePaths.services)
                    .where('isActive', isEqualTo: true)
                    .limit(3)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.error, color: Colors.red, size: 40),
                            const SizedBox(height: 10),
                            Text(
                              'seeker.error_loading_services'.tr(),
                              style: TextStyle(color: AppColors.secondary),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.search_off, color: AppColors.secondary, size: 40),
                            const SizedBox(height: 10),
                            Text(
                              'seeker.no_services_available'.tr(),
                              style: TextStyle(color: AppColors.secondary),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final serviceDocs = snapshot.data!.docs;

                  return Column(
                    children: serviceDocs.map((serviceDoc) {
                      try {
                        final serviceData = serviceDoc.data() as Map<String, dynamic>;
                        final serviceId = serviceDoc.id;
                        
                        return FutureBuilder<DocumentSnapshot>(
                          future: FirebaseFirestore.instance
                              .collection('users')
                              .doc(serviceData['providerId'])
                              .get(),
                          builder: (context, providerSnapshot) {
                            if (!providerSnapshot.hasData || !providerSnapshot.data!.exists) {
                              return const SizedBox.shrink();
                            }
                            
                            final providerData = providerSnapshot.data!.data() as Map<String, dynamic>;
                            return _buildPopularServiceCard(
                              {...serviceData, 'id': serviceId},
                              providerData,
                            );
                          },
                        );
                      } catch (e) {
                        print('Error building service card: $e');
                        return const SizedBox.shrink();
                      }
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavBar(currentIndex: 0),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AIChatbotScreen(),
            ),
          );
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.smart_toy),
        tooltip: 'home.ai_assistant'.tr(),
      ),
    );
  }

  // Welcome Header matching Provider Dashboard design
  Widget _buildWelcomeHeader() {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        // Debug logs
        print('=== HOME SCREEN DEBUG ===');
        print('UserProvider.isLoading: ${userProvider.isLoading}');
        print('UserProvider.currentUser is null: ${userProvider.currentUser == null}');
        
        if (userProvider.currentUser != null) {
          print('User fullName: ${userProvider.currentUser!.fullName}');
          print('User email: ${userProvider.currentUser!.email}');
          print('User phone: ${userProvider.currentUser!.phone}');
          print('User address: ${userProvider.currentUser!.address}');
          print('User latitude: ${userProvider.currentUser!.latitude}');
          print('User longitude: ${userProvider.currentUser!.longitude}');
        } else {
          print('❌ currentUser is NULL - checking Firebase Auth...');
          final authUser = FirebaseAuth.instance.currentUser;
          print('FirebaseAuth.currentUser: ${authUser?.uid}');
          print('FirebaseAuth.currentUser email: ${authUser?.email}');
        }
        
        // Try to get fullName, fallback to email, then "Guest"
        String userName = userProvider.currentUser?.fullName?.isNotEmpty == true
            ? userProvider.currentUser!.fullName!
            : (userProvider.currentUser?.email ?? 'Guest');
        String? profilePicture = userProvider.currentUser?.profilePicture;
        
        print('✅ Final display name: $userName');
        print('=======================');

        return Card(
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Profile Picture - tap to go to profile
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ProfileScreen(),
                          ),
                        );
                      },
                      child: CircleAvatar(
                        radius: 30,
                        backgroundImage:
                            profilePicture != null ? NetworkImage(profilePicture) : null,
                        backgroundColor: AppColors.primary.withOpacity(0.1),
                        child: profilePicture == null
                            ? Icon(Icons.person, color: AppColors.primary, size: 30)
                            : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'welcome_back'.tr(),
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.secondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            userName,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onBackground,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Chip(
                            label: Text('seeker.profile'.tr()),
                            backgroundColor: AppColors.primary.withOpacity(0.1),
                            labelStyle: TextStyle(color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const LanguageToggleButton(showText: true),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _loadCurrentPosition() async {
    final pos = await LocationService().getCurrentPosition();
    if (pos != null) {
      setState(() {
        _currentPosition = pos;
      });
    }
  }

  Widget _buildSearchBar() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
        decoration: InputDecoration(
          hintText: 'seeker.search_placeholder'.tr(),
          hintStyle: TextStyle(color: AppColors.hint),
          prefixIcon: Icon(Icons.search, color: AppColors.primary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        ),
      ),
    );
  }

  // Build Categories Grid - Load from Firestore (like service_categories_screen)
  Widget _buildCategoriesGrid() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(FirestorePaths.categories)
          .orderBy('name')
          .limit(6) // Show only 6 categories on home screen
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error, color: Colors.red, size: 40),
                const SizedBox(height: 10),
                Text('seeker.failed_load_categories'.tr()),
              ],
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.category, color: AppColors.secondary, size: 40),
                const SizedBox(height: 10),
                Text('seeker.no_categories_available'.tr()),
              ],
            ),
          );
        }

        final categories = snapshot.data!.docs;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(0),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.95,
          ),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final doc = categories[index];
            final category = doc.data() as Map<String, dynamic>;
            category['id'] = doc.id;

            return _buildCategoryGridItem(category, context);
          },
        );
      },
    );
  }

  // Build individual category grid item
  Widget _buildCategoryGridItem(Map<String, dynamic> category, BuildContext context) {
    return GestureDetector(
      onTap: () async {
        // Show loading indicator
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => Center(
            child: CircularProgressIndicator(),
          ),
        );

        try {
          final providers = await ProviderService().getProvidersByCategory(category['name']);
          Navigator.pop(context); // Remove loading

          if (context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CategoryProvidersScreen(
                  category: category,
                  providers: providers,
                ),
              ),
            );
          }
        } catch (e) {
          Navigator.pop(context); // Remove loading
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${'seeker.failed_load_providers'.tr()}: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              category['icon'] ?? '🔧',
              style: const TextStyle(fontSize: 32),
            ),
            const SizedBox(height: 8),
            Text(
              category['name'] ?? 'Category',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.onBackground,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            // Show provider count
            Text(
              '${(category['providerIds'] as List<dynamic>?)?.length ?? 0} ${'seeker.providers_count'.tr()}',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Add this extension for sorting
extension IterableExtension<E> on Iterable<E> {
  Iterable<E> sorted([int Function(E a, E b)? compare]) => [...this]..sort(compare);
}