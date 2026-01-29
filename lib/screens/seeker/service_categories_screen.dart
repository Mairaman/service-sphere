import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/screens/seeker/details_of_services.dart';
import 'package:service_sphere/services/firestore_paths.dart';
import 'package:service_sphere/models/service_model.dart';
import '../../utils/colors.dart';
import '../../widgets/bottom_nav_bar.dart';
import 'package:service_sphere/services/provider_service.dart';

class ServiceCategoriesScreen extends StatefulWidget { // CHANGED TO StatefulWidget
  const ServiceCategoriesScreen({Key? key}) : super(key: key);

  @override
  _ServiceCategoriesScreenState createState() => _ServiceCategoriesScreenState();
}

class _ServiceCategoriesScreenState extends State<ServiceCategoriesScreen> {
  String _searchQuery = '';
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('seeker.categories'.tr()),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              _showFilterDialog(context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          _buildSearchBar(),
          
          // Categories List
          Expanded(
            child: _buildCategoriesList(context),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavBar(currentIndex: 1),
    );
  }

  // Search Bar
  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(16),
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
        child: TextField(
          onChanged: (value) {
            setState(() {
              _searchQuery = value.toLowerCase();
            });
          },
          decoration: InputDecoration(
            hintText: 'browsing.search_categories'.tr(),
            hintStyle: TextStyle(color: AppColors.hint),
            prefixIcon: Icon(Icons.search, color: AppColors.primary),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ),
    );
  }

  // Categories List - load from Firestore with search
  Widget _buildCategoriesList(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
        stream: _firestore
          .collection(FirestorePaths.categories)
          .orderBy('name')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error, color: Colors.red, size: 50),
                SizedBox(height: 10),
                Text('browsing.failed_load_categories'.tr()),
              ],
            ),
          );
        }
        
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyCategoriesState();
        }

        // Filter categories by search query
        final categories = snapshot.data!.docs.where((doc) {
          if (_searchQuery.isEmpty) return true;
          final data = doc.data() as Map<String, dynamic>;
          final name = (data['name'] ?? '').toString().toLowerCase();
          return name.contains(_searchQuery);
        }).toList();

        if (categories.isEmpty && _searchQuery.isNotEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.search_off, color: AppColors.secondary, size: 50),
                SizedBox(height: 10),
                Text('browsing.no_categories_found'.tr(namedArgs: {'query': _searchQuery})),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.9,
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

  Widget _buildEmptyCategoriesState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.category, color: AppColors.secondary, size: 60),
          SizedBox(height: 16),
          Text(
            'browsing.no_categories_available'.tr(),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.onBackground,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'browsing.categories_appear_here'.tr(),
            style: TextStyle(
              color: AppColors.secondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Category Grid Item - FIXED: No more async calls inside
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
                content: Text('browsing.failed_load_providers'.tr() + ': $e'),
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
              category['name'] ?? 'browsing.category'.tr(),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.onBackground,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
            const SizedBox(height: 4),
            // Show provider count from providerIds array
            FutureBuilder<int>(
              future: _getProviderCount(category['id']),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Text(
                    'browsing.loading'.tr(),
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.secondary,
                    ),
                  );
                }
                
                final count = snapshot.data ?? 0;
                return Text(
                  '${count} ${'browsing.providers_count'.tr(namedArgs: {'count': count.toString(), 's': count != 1 ? 's' : ''})}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Get provider count from providerIds array
  Future<int> _getProviderCount(String categoryId) async {
    try {
      final doc = await _firestore.collection('categories').doc(categoryId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final providerIds = data['providerIds'] as List<dynamic>?;
        return providerIds?.length ?? 0;
      }
      return 0;
    } catch (e) {
      print('Error getting provider count: $e');
      return 0;
    }
  }

  // Provider fetching is delegated to ProviderService

  // Filter Dialog
  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            'browsing.filter_services'.tr(),
            style: TextStyle(
              color: AppColors.onBackground,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'browsing.sort_by'.tr(),
                style: TextStyle(
                  color: AppColors.onBackground,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              _buildFilterOption('browsing.most_popular'.tr(), true),
              _buildFilterOption('browsing.highest_rated'.tr(), false),
              _buildFilterOption('browsing.nearest_first'.tr(), false),
              _buildFilterOption('browsing.price_low_high'.tr(), false),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'booking.cancel'.tr(),
                style: TextStyle(color: AppColors.secondary),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: Text(
                'browsing.apply'.tr(),
                style: TextStyle(color: AppColors.onPrimary),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilterOption(String text, bool isSelected) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: isSelected ? AppColors.primary : AppColors.secondary,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              color: AppColors.onBackground,
            ),
          ),
        ],
      ),
    );
  }
}

// Screen for showing providers and their services in a specific category
class CategoryProvidersScreen extends StatefulWidget {
  final Map<String, dynamic> category;
  final List<Map<String, dynamic>> providers;

  const CategoryProvidersScreen({
    Key? key,
    required this.category,
    required this.providers,
  }) : super(key: key);

  @override
  _CategoryProvidersScreenState createState() => _CategoryProvidersScreenState();
}

class _CategoryProvidersScreenState extends State<CategoryProvidersScreen> {
  String _sortBy = 'rating';
  List<ServiceModel> _allServices = [];
  bool _isLoadingServices = true;
  Map<String, dynamic> _providersMap = {};

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices() async {
    try {
      print('🔍 DEBUG: Loading services for category "${widget.category['name']}"');

      // Step 1: Fetch all services in this category (ignore passed providers list)
      final servicesSnapshot = await FirebaseFirestore.instance
          .collection(FirestorePaths.services)
          .where('category', isEqualTo: widget.category['name'])
          .where('isActive', isEqualTo: true)
          .get();

      print('🔍 DEBUG: Found ${servicesSnapshot.docs.length} services in category');

      final services = <ServiceModel>[];
      final Map<String, dynamic> providersMap = {};
      
      // Step 2: Process each service and fetch provider details
      for (var doc in servicesSnapshot.docs) {
        try {
          final serviceData = doc.data();
          final service = ServiceModel.fromJson({...serviceData, 'id': doc.id});
          services.add(service);
          
          final providerId = service.providerId;
          
          // Fetch provider details if not already cached
          if (!providersMap.containsKey(providerId)) {
            final providerDoc = await FirebaseFirestore.instance
                .collection('providers')
                .doc(providerId)
                .get();
            
            if (providerDoc.exists) {
              final providerData = providerDoc.data() as Map<String, dynamic>;
              providersMap[providerId] = {
                'id': providerId,
                'name': providerData['fullName'] ?? providerData['name'] ?? 'booking.provider'.tr(),
                'fullName': providerData['fullName'] ?? providerData['name'] ?? 'booking.provider'.tr(),
                'rating': (providerData['rating'] ?? 0.0).toDouble(),
                'totalJobs': providerData['totalJobs'] ?? 0,
                'isVerified': providerData['isVerified'] ?? false,
                'profilePicture': providerData['profilePicture'],
              };
              print('✅ Fetched provider: $providerId');
            } else {
              // Fallback to users collection
              final userDoc = await FirebaseFirestore.instance
                  .collection('users')
                  .doc(providerId)
                  .get();
              if (userDoc.exists) {
                final userData = userDoc.data() as Map<String, dynamic>;
                providersMap[providerId] = {
                  'id': providerId,
                  'name': userData['fullName'] ?? userData['name'] ?? 'booking.provider'.tr(),
                  'fullName': userData['fullName'] ?? userData['name'] ?? 'booking.provider'.tr(),
                  'rating': (userData['rating'] ?? 0.0).toDouble(),
                  'totalJobs': userData['totalJobs'] ?? 0,
                  'isVerified': userData['isVerified'] ?? false,
                  'profilePicture': userData['profilePicture'],
                };
                print('✅ Fetched provider from users: $providerId');
              }
            }
          }
        } catch (e) {
          print('⚠️ Error processing service: $e');
        }
      }

      print('✅ Loaded ${services.length} services with provider details');

      setState(() {
        _providersMap = providersMap;
        _allServices = services;
        _isLoadingServices = false;
      });
    } catch (e) {
      print('❌ Error loading services: $e');
      setState(() {
        _isLoadingServices = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sortedServices = _sortServices(_allServices);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.category['name'] ?? 'browsing.category'.tr()),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.sort),
            onPressed: () {
              _showSortDialog(context);
            },
          ),
        ],
      ),
      body: _isLoadingServices
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : sortedServices.isEmpty
              ? _buildEmptyState()
              : _buildServicesList(sortedServices),
      bottomNavigationBar: BottomNavBar(currentIndex: 1),
    );
  }

  List<ServiceModel> _sortServices(List<ServiceModel> services) {
    List<ServiceModel> sortedServices = [...services];
    switch (_sortBy) {
      case 'rating':
        sortedServices.sort((a, b) {
          final ratingA = (_providersMap[a.providerId]['rating'] as num?)?.toDouble() ?? 0.0;
          final ratingB = (_providersMap[b.providerId]['rating'] as num?)?.toDouble() ?? 0.0;
          return ratingB.compareTo(ratingA);
        });
        break;
      case 'price_low':
        sortedServices.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'price_high':
        sortedServices.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'jobs':
        sortedServices.sort((a, b) {
          final jobsA = (_providersMap[a.providerId]['totalJobs'] as int?) ?? 0;
          final jobsB = (_providersMap[b.providerId]['totalJobs'] as int?) ?? 0;
          return jobsB.compareTo(jobsA);
        });
        break;
    }
    return sortedServices;
  }

  void _showSortDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: AppColors.surface,
            title: Text(
              'browsing.sort_providers'.tr(),
              style: TextStyle(
                color: AppColors.onBackground,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSortOption('browsing.highest_rated'.tr(), 'rating', Icons.star),
                _buildSortOption('browsing.price_low_high'.tr(), 'price_low', Icons.attach_money),
                _buildSortOption('browsing.price_high_low'.tr(), 'price_high', Icons.money_off),
                _buildSortOption('browsing.most_jobs'.tr(), 'jobs', Icons.work),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'booking.cancel'.tr(),
                  style: TextStyle(color: AppColors.secondary),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  this.setState(() {});
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
                child: Text(
                  'browsing.apply'.tr(),
                  style: TextStyle(color: AppColors.onPrimary),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSortOption(String text, String value, IconData icon) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: AppColors.primary, size: 20),
      title: Text(text, style: TextStyle(color: AppColors.onBackground)),
      trailing: Radio<String>(
        value: value,
        groupValue: _sortBy,
        onChanged: (String? newValue) {
          setState(() {
            _sortBy = newValue!;
          });
        },
        activeColor: AppColors.primary,
      ),
      onTap: () {
        setState(() {
          _sortBy = value;
        });
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: AppColors.secondary,
          ),
          const SizedBox(height: 16),
          Text(
            'browsing.no_providers_available'.tr(),
            style: TextStyle(
              fontSize: 18,
              color: AppColors.onBackground,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'browsing.no_providers_category'.tr(namedArgs: {'category': widget.category['name'] ?? ''}),
            style: TextStyle(
              fontSize: 14,
              color: AppColors.secondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildServicesList(List<ServiceModel> services) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: services.length,
      itemBuilder: (context, index) {
        final service = services[index];
        final provider = _providersMap[service.providerId] as Map<String, dynamic>?;
        if (provider == null) return const SizedBox.shrink();
        return _buildServiceCard(service, provider, context);
      },
    );
  }

  Widget _buildServiceCard(ServiceModel service, Map<String, dynamic> provider, BuildContext context) {
    final imageUrl = service.images?.isNotEmpty == true ? service.images!.first : null;
    final providerName = provider['name'] ?? provider['fullName'] ?? 'booking.provider'.tr();
    final rating = (provider['rating'] as num?)?.toStringAsFixed(1) ?? '0.0';
    final isVerified = provider['isVerified'] == true;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ServiceDetailsScreen(
              service: service,
              provider: provider,
              category: widget.category['name'],
            ),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service Image
            if (imageUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
                child: Image.network(
                  imageUrl,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 150,
                      color: AppColors.primaryVariant,
                      child: Center(
                        child: Icon(Icons.image_not_supported, color: AppColors.primary),
                      ),
                    );
                  },
                ),
              )
            else
              Container(
                height: 150,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.primaryVariant,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Center(
                  child: Icon(Icons.image, color: AppColors.primary, size: 40),
                ),
              ),

            // Service Details
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Service Title
                  Text(
                    service.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onBackground,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),

                  // Provider Name with Verification
                  Row(
                    children: [
                      Text(
                        'browsing.by'.tr(namedArgs: {'name': providerName}),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.verified, color: AppColors.primary, size: 14),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Service Description
                  Text(
                    service.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.secondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // Rating, Price and Category
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.star, color: Colors.amber, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            rating,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onBackground,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Rs ${service.price}/${service.unit ?? 'hr'}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryVariant,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          service.category,
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
