import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/screens/seeker/details_of_services.dart';
import 'package:service_sphere/services/firestore_paths.dart';
import 'package:service_sphere/models/service_model.dart';
import '../../utils/colors.dart';
import '../../widgets/bottom_nav_bar.dart';

class CategoryProvidersScreen extends StatefulWidget {
  final Map<String, dynamic> category;

  const CategoryProvidersScreen({
    Key? key,
    required this.category, required List<Map<String, dynamic>> providers,
  }) : super(key: key);

  @override
  _CategoryProvidersScreenState createState() => _CategoryProvidersScreenState();
}

class _CategoryProvidersScreenState extends State<CategoryProvidersScreen> {
  String _sortBy = 'rating';
  bool _isLoading = true;
  List<Map<String, dynamic>> _providers = [];
  Map<String, List<ServiceModel>> _providerServices = {};

  @override
  void initState() {
    super.initState();
    _loadCategoryProviders();
  }

  Future<void> _loadCategoryProviders() async {
    try {
      List<String> providerIds = [];

      // 1. Get category document to get providerIds
      // Handle both cases: category with ID and category loaded from stream
      if (widget.category['id'] != null && widget.category['id'].isNotEmpty) {
        final categoryDoc = await FirebaseFirestore.instance
            .collection(FirestorePaths.categories)
            .doc(widget.category['id'])
            .get();

        if (categoryDoc.exists) {
          final categoryData = categoryDoc.data() as Map<String, dynamic>;
          providerIds = (categoryData['providerIds'] as List<dynamic>?)?.cast<String>() ?? [];
        }
      } else {
        // If category doesn't have ID, use existing providerIds from passed data
        providerIds = (widget.category['providerIds'] as List<dynamic>?)?.cast<String>() ?? [];
      }

      if (providerIds.isEmpty) {
        setState(() {
          _isLoading = false;
          _providers = [];
        });
        return;
      }

      // 2. Get all providers in this category
      final providersSnapshot = await FirebaseFirestore.instance
          .collection(FirestorePaths.providers)
          .where(FieldPath.documentId, whereIn: providerIds)
          .get();

      final providers = <Map<String, dynamic>>[];
      final providerServices = <String, List<ServiceModel>>{};

      for (var doc in providersSnapshot.docs) {
        final provider = {...doc.data(), 'id': doc.id};
        providers.add(provider);
        providerServices[doc.id] = [];
      }

      // 3. Get services for each provider in this category
      final servicesSnapshot = await FirebaseFirestore.instance
          .collection(FirestorePaths.services)
          .where('category', isEqualTo: widget.category['name'])
          .where('isActive', isEqualTo: true)
          .where('providerId', whereIn: providerIds)
          .get();

      for (var doc in servicesSnapshot.docs) {
        final service = ServiceModel.fromJson({...doc.data(), 'id': doc.id});
        final providerId = service.providerId;
        
        if (providerServices.containsKey(providerId)) {
          providerServices[providerId]!.add(service);
        }
      }

      // 4. Sort providers
      final sortedProviders = _sortProviders(providers, providerServices);

      setState(() {
        _isLoading = false;
        _providers = sortedProviders;
        _providerServices = providerServices;
      });
    } catch (e) {
      print('Error loading category providers: $e');
      setState(() {
        _isLoading = false;
        _providers = [];
      });
    }
  }

  List<Map<String, dynamic>> _sortProviders(
    List<Map<String, dynamic>> providers,
    Map<String, List<ServiceModel>> providerServices,
  ) {
    List<Map<String, dynamic>> sortedProviders = [...providers];
    
    switch (_sortBy) {
      case 'rating':
        sortedProviders.sort((a, b) {
          final ratingA = (a['rating'] as num?)?.toDouble() ?? 0.0;
          final ratingB = (b['rating'] as num?)?.toDouble() ?? 0.0;
          return ratingB.compareTo(ratingA);
        });
        break;
      case 'jobs':
        sortedProviders.sort((a, b) {
          final jobsA = a['totalJobs'] as int? ?? 0;
          final jobsB = b['totalJobs'] as int? ?? 0;
          return jobsB.compareTo(jobsA);
        });
        break;
      case 'price_low':
        sortedProviders.sort((a, b) {
          final servicesA = providerServices[a['id']] ?? [];
          final servicesB = providerServices[b['id']] ?? [];
          final priceA = servicesA.isNotEmpty ? servicesA.first.price : 0;
          final priceB = servicesB.isNotEmpty ? servicesB.first.price : 0;
          return priceA.compareTo(priceB);
        });
        break;
      case 'price_high':
        sortedProviders.sort((a, b) {
          final servicesA = providerServices[a['id']] ?? [];
          final servicesB = providerServices[b['id']] ?? [];
          final priceA = servicesA.isNotEmpty ? servicesA.first.price : 0;
          final priceB = servicesB.isNotEmpty ? servicesB.first.price : 0;
          return priceB.compareTo(priceA);
        });
        break;
    }
    
    return sortedProviders;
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
                _buildSortOption('browsing.most_jobs'.tr(), 'jobs', Icons.work),
                _buildSortOption('browsing.price_low_high'.tr(), 'price_low', Icons.attach_money),
                _buildSortOption('browsing.price_high_low'.tr(), 'price_high', Icons.money_off),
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
                  setState(() {
                    _providers = _sortProviders(_providers, _providerServices);
                  });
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

  @override
  Widget build(BuildContext context) {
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
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _providers.isEmpty
              ? _buildEmptyState()
              : _buildProvidersList(),
      bottomNavigationBar: BottomNavBar(currentIndex: 1),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.person_search,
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

  Widget _buildProvidersList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _providers.length,
      itemBuilder: (context, index) {
        final provider = _providers[index];
        final providerServices = _providerServices[provider['id']] ?? [];
        return _buildProviderCard(provider, providerServices, context);
      },
    );
  }

  Widget _buildProviderCard(
    Map<String, dynamic> provider,
    List<ServiceModel> services,
    BuildContext context,
  ) {
    final providerName = provider['name'] ?? provider['fullName'] ?? 'booking.provider'.tr();
    final rating = (provider['rating'] as num?)?.toStringAsFixed(1) ?? '0.0';
    final totalJobs = provider['totalJobs'] as int? ?? 0;
    final isVerified = provider['isVerified'] == true;
    final profilePicture = provider['profilePicture'];
    final isAvailable = provider['isAvailable'] == true;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Provider Header
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Picture
                CircleAvatar(
                  radius: 30,
                  backgroundImage: profilePicture != null
                      ? NetworkImage(profilePicture)
                      : null,
                  child: profilePicture == null
                      ? Icon(Icons.person, color: Colors.white)
                      : null,
                  backgroundColor: AppColors.primary,
                ),
                SizedBox(width: 12),
                
                // Provider Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            providerName,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onBackground,
                            ),
                          ),
                          if (isVerified) ...[
                            SizedBox(width: 6),
                            Icon(Icons.verified, color: AppColors.primary, size: 16),
                          ],
                        ],
                      ),
                      SizedBox(height: 4),
                      
                      // Rating and Jobs
                      Row(
                        children: [
                          Icon(Icons.star, color: Colors.amber, size: 14),
                          SizedBox(width: 4),
                          Text(
                            rating,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(width: 12),
                          Icon(Icons.work, color: AppColors.secondary, size: 14),
                          SizedBox(width: 4),
                          Text(
                            '${totalJobs} ${'seeker.jobs_count'.tr()}',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                      
                      // Availability
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: isAvailable ? Colors.green : Colors.red,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 6),
                          Text(
                            isAvailable ? 'common.available'.tr() : 'common.not_available'.tr(),
                            style: TextStyle(
                              fontSize: 12,
                              color: isAvailable ? Colors.green : Colors.red,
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
          
          // Provider's Services
          if (services.isNotEmpty) ...[
            Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'browsing.services_offered'.tr(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 8),
                  ...services.map((service) {
                    return _buildServiceItem(service, context);
                  }).toList(),
                ],
              ),
            ),
          ],
          
          // View Provider Button
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // Navigate to provider details or service selection
                  _viewProviderServices(provider, services, context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                ),
                child: Text('browsing.view_services'.tr()),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceItem(ServiceModel service, BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ServiceDetailsScreen(
              service: service,
              provider: {}, // Will be fetched in details screen
              category: widget.category['name'],
            ),
          ),
        );
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 8),
        padding: EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    service.description,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Rs ${service.price}/${service.unit ?? 'booking.hours'.tr()}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _viewProviderServices(
    Map<String, dynamic> provider,
    List<ServiceModel> services,
    BuildContext context,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'browsing.select_service'.tr(),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              SizedBox(height: 16),
              Text(
                'browsing.choose_from_provider_services'.tr(namedArgs: {'name': provider['name'] ?? 'booking.provider'.tr()}),
                style: TextStyle(color: AppColors.secondary),
              ),
              SizedBox(height: 16),
              ...services.map((service) {
                return ListTile(
                  leading: Icon(Icons.work, color: AppColors.primary),
                  title: Text(service.title),
                  subtitle: Text('Rs ${service.price}/${service.unit ?? 'booking.hours'.tr()}'),
                  trailing: Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.pop(context);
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
                );
              }).toList(),
            ],
          ),
        );
      },
    );
  }
}