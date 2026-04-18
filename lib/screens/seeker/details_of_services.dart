import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/models/service_model.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/screens/seeker/booking/booking_confirmation_screen.dart';
import 'package:service_sphere/screens/seeker/provider_portfolio_screen.dart';
import 'package:service_sphere/screens/shared/chat_detail_screen.dart';

class ServiceDetailsScreen extends StatefulWidget {
  final ServiceModel service;
  final Map<String, dynamic> provider;
  final String category;

  const ServiceDetailsScreen({
    Key? key,
    required this.service,
    required this.provider,
    required this.category,
  }) : super(key: key);

  @override
  _ServiceDetailsScreenState createState() => _ServiceDetailsScreenState();
}

class _ServiceDetailsScreenState extends State<ServiceDetailsScreen> {
  bool _isBookmarked = false;
  List<ServiceModel> _otherServices = [];

  @override
  void initState() {
    super.initState();
    _loadOtherServices();
  }

  Future<void> _loadOtherServices() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('services')
          .where('providerId', isEqualTo: widget.provider['id'])
          .where('id', isNotEqualTo: widget.service.id) // Exclude current service
          .limit(3)
          .get();

      final services = snapshot.docs.map((doc) => ServiceModel.fromJson({...doc.data(), 'id': doc.id})).toList();
      setState(() {
        _otherServices = services;
      });
    } catch (e) {
      print('Error loading other services: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final provider = widget.provider;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(service.title),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          IconButton(
            icon: Icon(_isBookmarked ? Icons.favorite : Icons.favorite_border),
            color: _isBookmarked ? Colors.red : AppColors.onBackground,
            onPressed: () {
              setState(() {
                _isBookmarked = !_isBookmarked;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(_isBookmarked ? "service_details.added_to_favorites".tr() : "service_details.removed_from_favorites".tr()),
                  backgroundColor: AppColors.primary,
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildServiceGallery(service),
            const SizedBox(height: 24),
            
            // Service Title and Price
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    service.title,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                ),
                Text(
                  "Rs ${service.price}",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            // Category and Rating
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    service.category,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.star, color: Colors.amber, size: 18),
                const SizedBox(width: 4),
                Text(
                  service.ratingFormatted ?? "0.0",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onBackground,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  "service_details.bookings_count".tr(namedArgs: {'count': '0'}),
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            
            // Provider Info Card (Clickable to Portfolio)
            _buildProviderInfoCard(provider, context),
            const SizedBox(height: 24),
            
            // Service Description
            _buildSectionTitle("booking.service_description".tr()),
            const SizedBox(height: 12),
            Text(
              service.description,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.onBackground,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 24),
            
            // Service Details
            _buildSectionTitle("service_details.title".tr()),
            const SizedBox(height: 12),
            _buildServiceDetails(service),
            const SizedBox(height: 24),
            
            // Pricing Details
            _buildSectionTitle("service_details.billing".tr()),
            const SizedBox(height: 12),
            _buildPricingCard(service),
            const SizedBox(height: 24),
            
            // Other Services by this Provider
            if (_otherServices.isNotEmpty) ...[
              _buildOtherServicesSection(),
              const SizedBox(height: 24),
            ],
            
            // Tags
            if (service.tags != null && service.tags!.isNotEmpty)
              _buildTagsSection(service),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(service, provider),
    );
  }

  Widget _buildServiceGallery(ServiceModel service) {
    final images = service.images ?? [];
    if (images.isEmpty) {
      return Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.primaryVariant,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.handyman, color: AppColors.primary, size: 50),
            const SizedBox(height: 12),
            Text(
              "service_details.service_image".tr(),
              style: TextStyle(color: AppColors.secondary),
            ),
          ],
        ),
      );
    }
    
    return Column(
      children: [
        Container(
          height: 200,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            image: DecorationImage(
              image: NetworkImage(images.first),
              fit: BoxFit.cover,
            ),
          ),
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 60,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.only(right: 8),
                  width: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    image: DecorationImage(
                      image: NetworkImage(images[index]),
                      fit: BoxFit.cover,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildProviderInfoCard(Map<String, dynamic> provider, BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('providers')
          .doc(provider['id'] ?? widget.service.providerId)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          // Fallback to provided data if not found in providers collection
          return _buildProviderInfoCardContent(provider, context);
        }

        // Use fresh data from Firestore
        final providerData = {...provider, ...snapshot.data!.data() as Map<String, dynamic>};
        return _buildProviderInfoCardContent(providerData, context);
      },
    );
  }

  Widget _buildProviderInfoCardContent(Map<String, dynamic> provider, BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          final providerId = provider['id'] ?? widget.service.providerId;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ProviderPortfolioScreen(
                provider: provider,
                providerId: providerId,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundImage: provider["profilePicture"] != null
                        ? NetworkImage(provider["profilePicture"])
                        : null,
                    backgroundColor: AppColors.primaryVariant,
                    child: provider["profilePicture"] == null
                        ? Icon(Icons.person, color: AppColors.primary, size: 30)
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          provider["fullName"] ?? provider["name"] ?? "booking.provider".tr(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          provider["profession"] ?? "Service Provider",
                          style: TextStyle(
                            color: AppColors.secondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.star, color: Colors.amber, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              (provider["rating"] as num?)?.toStringAsFixed(1) ?? "0.0",
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(width: 12),
                            Icon(Icons.work, color: AppColors.primary, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              "${provider["totalJobs"] ?? 0} ${'home.jobs'.tr()}",
                              style: TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, size: 18, color: AppColors.secondary),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                "service_details.tap_view_all_services".tr(),
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.secondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.onBackground,
      ),
    );
  }

  Widget _buildServiceDetails(ServiceModel service) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _buildDetailRow("booking.duration".tr(), service.duration != null ? "${service.duration} ${'service_details.minutes'.tr()}" : "service_details.flexible".tr()),
          const Divider(),
          _buildDetailRow("booking.service_type".tr(), service.category),
          const Divider(),
          _buildDetailRow("service_details.unit".tr(), service.unit ?? "service_details.per_service".tr()),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.secondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.onBackground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPricingCard(ServiceModel service) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "service_details.service_price".tr(),
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.onBackground,
                ),
              ),
              Text(
                "Rs ${service.price}",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (service.unit != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "service_details.billing".tr(),
                  style: TextStyle(
                    color: AppColors.secondary,
                  ),
                ),
                Text(
                  service.unit!,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: AppColors.onBackground,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildOtherServicesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle("service_details.other_services_by_provider".tr()),
        const SizedBox(height: 12),
        Column(
          children: _otherServices.map((otherService) {
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: AppColors.primaryVariant,
                    image: (otherService.images ?? []).isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(otherService.images!.first),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: (otherService.images ?? []).isEmpty
                      ? Icon(Icons.handyman, color: AppColors.primary)
                      : null,
                ),
                title: Text(otherService.title),
                subtitle: Text("Rs ${otherService.price}"),
                trailing: Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ServiceDetailsScreen(
                        service: otherService,
                        provider: widget.provider,
                        category: otherService.category,
                      ),
                    ),
                  );
                },
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProviderPortfolioScreen(provider: widget.provider),
                ),
              );
            },
            icon: Icon(Icons.view_list, size: 16),
            label: Text("service_details.view_all_services".tr()),
          ),
        ),
      ],
    );
  }

  Widget _buildTagsSection(ServiceModel service) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle("service_details.skills_expertise".tr()),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: service.tags!
              .map(
                (tag) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primaryVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tag,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  Widget _buildBottomBar(ServiceModel service, Map<String, dynamic> provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () {
                // Ensure provider has required fields
                final providerId = provider['id'] ?? provider['uid'] ?? provider['providerId'] ?? '';
                final providerName = provider['name'] ?? provider['fullName'] ?? 'Provider';
                
                if (providerId.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: Provider ID not found'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChatDetailScreen(
                      provider: {
                        'id': providerId,
                        'name': providerName,
                      },
                    ),
                  ),
                );
              },
              icon: Icon(Icons.chat, color: AppColors.primary),
              label: Text("booking.chat".tr(), style: TextStyle(color: AppColors.primary)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BookingConfirmationScreen(
                      provider: provider,
                      category: service.category,
                      service: service,
                    ),
                  ),
                );
              },
              icon: Icon(Icons.calendar_today, size: 20),
              label: Text("booking.book_now".tr()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}