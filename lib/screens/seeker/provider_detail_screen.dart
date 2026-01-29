import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:service_sphere/screens/shared/chat_detail_screen.dart';
import 'booking/booking_confirmation_screen.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../utils/colors.dart';
import '../../services/firestore_paths.dart';
import 'package:service_sphere/screens/shared/reviews_screen.dart';

class ProviderDetailScreen extends StatefulWidget {
  final Map<String, dynamic> provider;
  final String? category;

  const ProviderDetailScreen({Key? key, required this.provider, this.category}) : super(key: key);

  @override
  _ProviderDetailScreenState createState() => _ProviderDetailScreenState();
}

class _ProviderDetailScreenState extends State<ProviderDetailScreen> {
  bool _isBookmarked = false;

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('provider.title'.tr()),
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

              // Show confirmation
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(_isBookmarked ? 'favorites.add_to_favorites'.tr() : 'favorites.remove_from_favorites'.tr()),
                  backgroundColor: AppColors.primary,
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
            // Provider Header Card
            _buildProviderHeader(provider),
            const SizedBox(height: 24),

            // Service Portfolio
            _buildServicePortfolio(provider),
            const SizedBox(height: 24),

            // Service Pricing Breakdown
            _buildPricingBreakdown(provider),
            const SizedBox(height: 24),

            // About Section
            _buildAboutSection(provider),
            const SizedBox(height: 24),

            // Skills Section
              _buildSkillsSection(provider),
              const SizedBox(height: 24),

              // Reviews Section
              _buildReviewsSection(provider),
              const SizedBox(height: 32),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavBar(currentIndex: 1),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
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
            backgroundColor: AppColors.secondary,
            child: const Icon(Icons.chat),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 60,
            child: FloatingActionButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BookingConfirmationScreen(
                      provider: provider,
                      category: widget.category ?? provider['category'] ?? provider['profession'],
                    ),
                  ),
                );
              },
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.calendar_today),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderHeader(Map<String, dynamic> provider) {
    final name = provider['name'] ?? provider['fullName'] ?? 'Provider';
    final category = provider['category'] ?? provider['profession'] ?? 'Service Provider';
    final rating = (provider['rating'] ?? 0).toDouble();
    final totalJobs = provider['totalJobs'] ?? 0;
    final isVerified = provider['isVerified'] ?? false;
    final profilePicture = provider['profilePicture'];

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Avatar (use image if available)
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primaryVariant,
                borderRadius: BorderRadius.circular(50),
              ),
              child: profilePicture != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(50),
                      child: Image.network(
                        profilePicture,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Icon(Icons.person, size: 60, color: AppColors.primary),
                      ),
                    )
                  : Icon(Icons.person, size: 60, color: AppColors.primary),
            ),
            const SizedBox(height: 16),

            // Name and Category
            Text(
              name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              category,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 12),

            // Rating and Reviews
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.star, color: Colors.amber, size: 20),
                const SizedBox(width: 4),
                Text(
                  '${rating.toStringAsFixed(1)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(width: 16),
                Text(
                  '$totalJobs ${'seeker.jobs_count'.tr()}',
                  style: TextStyle(color: AppColors.secondary),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Verification Badge
            if (isVerified)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified, color: AppColors.primary, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      'provider.verified_professional'.tr(),
                      style: TextStyle(color: AppColors.primary, fontSize: 12),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildServicePortfolio(Map<String, dynamic> provider) {
    final providerId = provider['id'] ?? provider['uid'] ?? provider['providerId'] ?? '';
    final portfolio = (provider['portfolio'] as List<dynamic>?)
        ?.map((item) => Map<String, dynamic>.from(item))
        .toList()
        .where((item) {
          // Filter by providerId if present, otherwise include all
          final itemProviderId = item['providerId'] as String?;
          if (itemProviderId != null && itemProviderId.isNotEmpty) {
            return itemProviderId == providerId;
          }
          return true; // Include items without providerId for backward compatibility
        })
        .toList() ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'provider.service_portfolio'.tr(),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (portfolio.isEmpty)
          Container(
            height: 120,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.primaryVariant,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.image_not_supported, color: AppColors.primary, size: 40),
                const SizedBox(height: 8),
                Text('provider.no_portfolio_images'.tr(), style: TextStyle(color: AppColors.secondary)),
              ],
            ),
          )
        else
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: portfolio.length,
              itemBuilder: (context, index) {
                final item = portfolio[index];
                final img = item['imageUrl'] as String?;
                return Container(
                  width: 120,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: img != null
                        ? Image.network(
                            img,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return Container(
                                color: AppColors.primaryVariant,
                                child: Center(child: CircularProgressIndicator()),
                              );
                            },
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: AppColors.primaryVariant,
                                child: Icon(Icons.broken_image, color: AppColors.primary, size: 40),
                              );
                            },
                          )
                        : Container(
                            color: AppColors.primaryVariant,
                            child: Icon(Icons.image, color: AppColors.secondary, size: 40),
                          ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildPricingBreakdown(Map<String, dynamic> provider) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'provider.service_pricing'.tr(),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildPricingRow('provider.hourly_rate'.tr(), 'Rs ${provider['hourlyRate']}${ 'pricing.per_hour'.tr()}'),
            const Divider(height: 20),
            _buildPricingRow('provider.estimated_project'.tr(), 'Rs ${(provider['hourlyRate'] as int) * 4}'),
            const Divider(height: 20),
            _buildPricingRow('provider.service_fee'.tr(), 'Rs 100'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'provider.total_hours'.tr(namedArgs: {'hours': '4'}),
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    'Rs ${(provider['hourlyRate'] as int) * 4 + 100}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPricingRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: AppColors.secondary)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildAboutSection(Map<String, dynamic> provider) {
    final skillsList = (provider['skills'] as List<dynamic>?)?.cast<String>() ?? [];
    final topSkill = skillsList.isNotEmpty ? skillsList[0].toString().toLowerCase() : provider['category']?.toString().toLowerCase() ?? provider['profession']?.toString().toLowerCase() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'provider.about'.tr(),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Text(
          'Professional ${provider['category']?.toString().toLowerCase() ?? provider['profession']?.toString().toLowerCase() ?? 'service provider'} with ${provider['totalJobs'] ?? 0} completed projects. Specializing in $topSkill.',
          style: TextStyle(
            color: AppColors.onBackground,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildSkillsSection(Map<String, dynamic> provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'provider.skills_expertise'.tr(),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Builder(builder: (context) {
          final skills = (provider['skills'] as List<dynamic>?)?.cast<String>() ?? [];
          if (skills.isEmpty) {
            return Text('provider.no_skills_listed'.tr(), style: TextStyle(color: AppColors.secondary));
          }

          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: skills.map((skill) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primaryVariant,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  skill.toString(),
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
          );
        }),
      ],
    );
  }

  Widget _buildReviewsSection(Map<String, dynamic> provider) {
    return Container(
      margin: EdgeInsets.only(top: 20),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'provider.reviews_ratings'.tr(),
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
                    MaterialPageRoute(
                      builder: (context) => ReviewsScreen(provider: provider),
                    ),
                  );
                },
                child: Text('provider.view_all'.tr()),
              ),
            ],
          ),
          SizedBox(height: 12),

          // Rating Summary
          Row(
            children: [
              Icon(Icons.star, color: Colors.amber, size: 24),
              SizedBox(width: 8),
              Text(
                '${(provider['rating'] ?? 0.0).toStringAsFixed(1)}',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(width: 8),
              Text(
                '(${provider['totalReviews'] ?? provider['totalJobs'] ?? 0} reviews)',
                style: TextStyle(color: AppColors.secondary),
              ),
            ],
          ),

          SizedBox(height: 16),

          // Recent Reviews
          FutureBuilder<QuerySnapshot>(
            future: FirebaseFirestore.instance
                .collection(FirestorePaths.bookings)
                .where('providerId', isEqualTo: provider['id'])
                .where('rating', isGreaterThan: 0)
                .orderBy('reviewedAt', descending: true)
                .limit(3)
                .get(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Text('provider.no_reviews_yet'.tr(), style: TextStyle(color: AppColors.secondary));
              }

              final docs = snapshot.data!.docs;
              return Column(
                children: docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final rating = (data['rating'] ?? 0).toDouble();
                  final reviewText = data['review'] ?? '';
                  final seekerName = data['seekerName'] ?? 'User';
                  final date = (data['reviewedAt'] as Timestamp?)?.toDate();

                  return Container(
                    margin: EdgeInsets.only(bottom: 12),
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(seekerName, style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.onBackground)),
                            Text(
                              date != null ? '${date.year}-${date.month.toString().padLeft(2,'0')}-${date.day.toString().padLeft(2,'0')}' : '',
                              style: TextStyle(color: AppColors.secondary, fontSize: 12),
                            ),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            ...List.generate(5, (i) => Icon(i < rating.round() ? Icons.star : Icons.star_border, color: Colors.amber, size: 16)),
                            SizedBox(width: 8),
                            Text(rating.toString(), style: TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                        if (reviewText.toString().isNotEmpty) ...[
                          SizedBox(height: 8),
                          Text(reviewText.toString(), style: TextStyle(color: AppColors.onBackground)),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
