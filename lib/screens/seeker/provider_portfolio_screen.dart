import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/models/service_model.dart';
import 'package:service_sphere/screens/seeker/details_of_services.dart';
import 'package:service_sphere/services/firestore_paths.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/widgets/bottom_nav_bar.dart';

class ProviderPortfolioScreen extends StatefulWidget {
  final Map<String, dynamic> provider;
  final String? providerId; // Optional: direct provider ID

  const ProviderPortfolioScreen({
    Key? key,
    required this.provider,
    this.providerId,
  }) : super(key: key);

  @override
  _ProviderPortfolioScreenState createState() => _ProviderPortfolioScreenState();
}

class _ProviderPortfolioScreenState extends State<ProviderPortfolioScreen> {
  String _selectedCategory = 'All';
  List<String> _categories = ['All'];
  Map<String, dynamic> _fullProviderData = {};
  bool _isLoadingProviderData = true;

  @override
  void initState() {
    super.initState();
    print('=== ProviderPortfolioScreen INIT START ===');
    print('[InitState] Provider object: ${widget.provider}');
    _fetchFullProviderData();
    print('=== ProviderPortfolioScreen INIT END ===');
  }

  Future<void> _fetchFullProviderData() async {
    try {
      print('[FetchProvider] widget.provider: ${widget.provider}');
      print('[FetchProvider] widget.provider.isEmpty: ${widget.provider.isEmpty}');
      print('[FetchProvider] widget.providerId: ${widget.providerId}');
      
      // Try to get providerId from multiple sources
      var providerId = widget.providerId ?? 
                       widget.provider['id'] ?? 
                       widget.provider['uid'] ?? 
                       widget.provider['providerId'];
      
      print('[FetchProvider] Extracted Provider ID: $providerId');
      
      if (providerId == null || providerId.toString().isEmpty) {
        print('[FetchProvider] ERROR: No provider ID found anywhere');
        setState(() {
          _fullProviderData = {};
          _isLoadingProviderData = false;
        });
        return;
      }

      print('[FetchProvider] Attempting to fetch from providers collection...');
      // Try to fetch from providers collection first
      var doc = await FirebaseFirestore.instance
          .collection('providers')
          .doc(providerId.toString())
          .get();

      print('[FetchProvider] Providers collection result: exists=${doc.exists}');

      // If not found, try users collection
      if (!doc.exists) {
        print('[FetchProvider] Not found in providers, trying users collection...');
        doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(providerId.toString())
            .get();
        print('[FetchProvider] Users collection result: exists=${doc.exists}');
      }

      if (doc.exists) {
        final providerData = doc.data() as Map<String, dynamic>;
        print('[FetchProvider] Full provider data retrieved: ${providerData.keys.toList()}');
        setState(() {
          _fullProviderData = providerData;
          _isLoadingProviderData = false;
        });
        _loadCategories();
      } else {
        print('[FetchProvider] Provider document not found in either collection');
        setState(() {
          _fullProviderData = widget.provider.isNotEmpty ? widget.provider : {};
          _isLoadingProviderData = false;
        });
        _loadCategories();
      }
    } catch (e) {
      print('[FetchProvider] Error fetching provider data: $e');
      setState(() {
        _fullProviderData = widget.provider.isNotEmpty ? widget.provider : {};
        _isLoadingProviderData = false;
      });
      _loadCategories();
    }
  }

  void _loadCategories() async {
    try {
      // Use widget.providerId first, then fall back to provider object
      final providerId = widget.providerId ?? 
                         widget.provider['id'] ?? 
                         widget.provider['uid'] ?? 
                         widget.provider['providerId'];
      
      print('[LoadCategories] Provider ID: $providerId');
      print('[LoadCategories] Provider ID type: ${providerId.runtimeType}');
      
      if (providerId == null || providerId.toString().isEmpty) {
        print('[LoadCategories] Provider ID is null or empty');
        return;
      }
      
      print('[LoadCategories] Querying services...');
      
      // Query all active services and filter by providerId in memory
      final servicesSnapshot = await FirebaseFirestore.instance
          .collection(FirestorePaths.services)
          .where('isActive', isEqualTo: true)
          .get();

      print('[LoadCategories] Found ${servicesSnapshot.docs.length} total active services');
      
      // Filter by providerId in memory
      final providerServices = servicesSnapshot.docs.where((doc) {
        final data = doc.data();
        final docProviderId = data['providerId']?.toString() ?? '';
        return docProviderId == providerId.toString();
      }).toList();
      
      print('[LoadCategories] Found ${providerServices.length} services for this provider');
      
      if (providerServices.isNotEmpty) {
        for (var doc in providerServices.take(3)) {
          final service = doc.data();
          print('[LoadCategories] Sample service providerId: "${service['providerId']}", category: "${service['category']}"');
        }
      }

      final categories = <String>{'All'};
      for (var doc in providerServices) {
        final service = doc.data();
        if (service['category'] != null) {
          categories.add(service['category']);
        }
      }

      print('[LoadCategories] Categories: $categories');

      setState(() {
        _categories = categories.toList();
      });
    } catch (e) {
      print('[LoadCategories] Error loading categories: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    print('=== BUILD CALLED ===');
    
    if (_isLoadingProviderData) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Loading...'),
          backgroundColor: AppColors.primary,
        ),
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    // Use fetched full provider data, fallback to widget.provider
    final provider = _fullProviderData.isNotEmpty ? _fullProviderData : widget.provider;
    
    print('[Build] Using provider with ${provider.length} keys');
    print('[Build] Full provider: $provider');
    
    final name = provider['name'] ?? provider['fullName'] ?? provider['userName'] ?? 'Unknown Provider';
    final category = provider['category'] ?? provider['profession'] ?? provider['serviceCategory'] ?? 'Service Provider';
    final rating = (provider['rating'] as num?)?.toDouble() ?? 0.0;
    final totalJobs = provider['totalJobs'] ?? provider['completedJobs'] ?? 0;
    final isVerified = provider['isVerified'] ?? false;
    final profilePicture = provider['profilePicture'];
    final providerId = provider['id'] ?? provider['uid'] ?? provider['providerId'];

    print('[Build] Extracted values:');
    print('  Name: $name');
    print('  Category: $category');
    print('  Provider ID: $providerId');
    print('  Rating: $rating');
    print('  Total Jobs: $totalJobs');

    if (provider.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Error'),
          backgroundColor: AppColors.primary,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, color: Colors.red, size: 50),
              const SizedBox(height: 16),
              const Text('Error: Provider data not available'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('$name Portfolio'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Provider Header Card
            _buildProviderHeader(
              name: name,
              category: category,
              rating: rating,
              totalJobs: totalJobs,
              isVerified: isVerified,
              profilePicture: profilePicture,
              provider: provider,
            ),
            const SizedBox(height: 24),

            // Provider Details
            _buildProviderDetails(provider),
            const SizedBox(height: 24),

            // Category Filter
            _buildCategoryFilter(),
            const SizedBox(height: 16),

            // Services List
            _buildServicesList(),
            const SizedBox(height: 24),

            // Portfolio Works Section
            _buildPortfolioWorks(provider),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildProviderHeader({
    required String name,
    required String category,
    required double rating,
    required int totalJobs,
    required bool isVerified,
    String? profilePicture,
    required Map<String, dynamic> provider,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Profile Picture
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: AppColors.primaryVariant,
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: AppColors.onPrimary, width: 3),
              image: profilePicture != null
                  ? DecorationImage(
                      image: NetworkImage(profilePicture),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: profilePicture == null
                ? Center(
                    child: Icon(
                      Icons.person,
                      size: 50,
                      color: AppColors.onPrimary,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 12),

          // Name
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onPrimary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isVerified)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.verified,
                    color: Colors.amber,
                    size: 24,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Category
          Text(
            category,
            style: TextStyle(
              fontSize: 16,
              color: AppColors.onPrimary.withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 12),

          // Rating and Jobs
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.star, color: Colors.amber, size: 20),
              const SizedBox(width: 4),
              Text(
                rating.toStringAsFixed(1),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onPrimary,
                ),
              ),
              const SizedBox(width: 16),
              Icon(Icons.work, color: AppColors.onPrimary, size: 18),
              const SizedBox(width: 4),
              Text(
                '$totalJobs jobs completed',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.onPrimary.withOpacity(0.9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProviderDetails(Map<String, dynamic> provider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'About',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.onBackground,
            ),
          ),
          const SizedBox(height: 12),
          if (provider['address'] != null)
            _buildDetailItem(
              icon: Icons.location_on,
              label: provider['address'],
            ),
          if (provider['phone'] != null)
            _buildDetailItem(
              icon: Icons.phone,
              label: provider['phone'],
            ),
          if (provider['email'] != null)
            _buildDetailItem(
              icon: Icons.email,
              label: provider['email'],
            ),
        ],
      ),
    );
  }

  Widget _buildDetailItem({required IconData icon, required String label}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.onBackground,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Services by Category',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.onBackground,
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _categories.map((category) {
                final isSelected = _selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = category;
                      });
                    },
                    backgroundColor: AppColors.surface,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: isSelected ? AppColors.onPrimary : AppColors.onBackground,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                    side: BorderSide(
                      color: isSelected ? AppColors.primary : AppColors.hint,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesList() {
    // Use widget.providerId first, then fall back to provider object
    final providerId = widget.providerId ?? 
                       widget.provider['id'] ?? 
                       widget.provider['uid'] ?? 
                       widget.provider['providerId'];

    print('[ServicesList] Provider ID: $providerId');
    print('[ServicesList] Provider ID type: ${providerId.runtimeType}');
    print('[ServicesList] Provider ID toString: ${providerId.toString()}');
    print('[ServicesList] Selected category: $_selectedCategory');
    print('[ServicesList] Full provider object keys: ${widget.provider.keys.toList()}');

    if (providerId == null || providerId.toString().isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error, color: Colors.red, size: 50),
            const SizedBox(height: 12),
            Text(
              'Error: Provider ID not found',
              style: TextStyle(color: Colors.red),
            ),
          ],
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(FirestorePaths.services)
          .where('isActive', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        print('[ServicesList] Snapshot state: ${snapshot.connectionState}');
        print('[ServicesList] Snapshot has data: ${snapshot.hasData}');
        print('[ServicesList] Snapshot has error: ${snapshot.hasError}');
        
        if (snapshot.hasError) {
          print('[ServicesList] Error: ${snapshot.error}');
          print('[ServicesList] Error stackTrace: ${snapshot.stackTrace}');
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error, color: Colors.red, size: 50),
                const SizedBox(height: 12),
                Text('Error: ${snapshot.error}'),
              ],
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          print('[ServicesList] No services found');
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.business, color: AppColors.secondary, size: 50),
                  const SizedBox(height: 12),
                  Text(
                    'No services available',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        print('[ServicesList] Found ${snapshot.data!.docs.length} total services in Firestore');
        
        // Filter by providerId in memory (safest approach to avoid index issues)
        final filteredByProvider = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final docProviderId = data['providerId']?.toString() ?? '';
          final matches = docProviderId == providerId.toString();
          
          if (!matches && snapshot.data!.docs.length < 20) {
            // Only log details if we have a small result set
            print('[ServicesList] Doc ID: ${doc.id}, docProviderId: "$docProviderId", expected: "$providerId", matches: $matches');
          }
          
          return matches;
        }).toList();

        print('[ServicesList] After filtering by providerId: ${filteredByProvider.length} services');

        // Filter services by category
        final services = filteredByProvider
            .map((doc) => ServiceModel.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id}))
            .where((service) {
              if (_selectedCategory == 'All') return true;
              return service.category == _selectedCategory;
            })
            .toList();

        print('[ServicesList] After category filter: ${services.length} services');

        if (services.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: Text(
                'No services in this category',
                style: TextStyle(color: AppColors.secondary),
              ),
            ),
          );
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: services.map((service) {
              return _buildServiceCard(service, context);
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildServiceCard(ServiceModel service, BuildContext context) {
    final imageUrl = service.images?.isNotEmpty == true ? service.images!.first : null;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ServiceDetailsScreen(
              service: service,
              provider: widget.provider,
              category: service.category,
            ),
          ),
        );
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                  const SizedBox(height: 8),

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

                  // Price and Category
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Rs ${service.price}/${service.unit ?? 'hour'}',
                        style: TextStyle(
                          fontSize: 16,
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
                            fontSize: 11,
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

  Widget _buildPortfolioWorks(Map<String, dynamic> provider) {
    final portfolio = (provider['portfolio'] as List<dynamic>?)?.map((item) => Map<String, dynamic>.from(item)).toList() ?? [];

    if (portfolio.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Work Portfolio',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.onBackground,
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.8,
            ),
            itemCount: portfolio.length,
            itemBuilder: (context, index) {
              final item = portfolio[index];
              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12),
                          topRight: Radius.circular(12),
                        ),
                        child: item['imageUrl'] != null
                            ? Image.network(
                                item['imageUrl'],
                                width: double.infinity,
                                fit: BoxFit.cover,
                              )
                            : Container(color: AppColors.primaryVariant),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item['title'] ?? 'Work Item',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (item['description'] != null && item['description'].toString().isNotEmpty)
                            Text(
                              item['description'],
                              style: TextStyle(fontSize: 11, color: AppColors.secondary),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
