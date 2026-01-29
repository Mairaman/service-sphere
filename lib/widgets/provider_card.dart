import 'package:flutter/material.dart';
import '../../utils/colors.dart';

class ProviderCard extends StatelessWidget {
  final Map<String, dynamic> provider;
  final bool showDistance;
  final VoidCallback? onTap;
  final VoidCallback? onView;
  final VoidCallback? onBook;
  final VoidCallback? onFavoriteTap;
  final bool isFavorite;

  const ProviderCard({
    Key? key,
    required this.provider,
    this.showDistance = true,
    this.onTap,
    this.onView,
    this.onBook,
    this.onFavoriteTap,
    this.isFavorite = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final name = provider['name'] ?? provider['fullName'] ?? 'Provider';
    final rating = (provider['rating'] ?? 0).toDouble();
    final totalJobs = provider['totalJobs'] ?? 0;
    final isVerified = provider['isVerified'] ?? false;
    final distance = provider['distance']?.toStringAsFixed(1);
    final profilePicture = provider['profilePicture'];

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onView ?? onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with avatar and basic info
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(30),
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
                              color: AppColors.primary,
                              size: 30,
                            ),
                          )
                        : null,
                  ),
                  SizedBox(width: 12),

                  // Name and basic info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.onBackground,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isVerified)
                              Icon(Icons.verified, color: AppColors.primary, size: 16),
                          ],
                        ),
                        SizedBox(height: 8),

                        // Rating and jobs
                        Row(
                          children: [
                            Icon(Icons.star, color: Colors.amber, size: 16),
                            SizedBox(width: 4),
                            Text(
                              rating.toStringAsFixed(1),
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: AppColors.onBackground,
                              ),
                            ),
                            SizedBox(width: 8),
                            Icon(Icons.work, color: AppColors.secondary, size: 14),
                            SizedBox(width: 4),
                            Text(
                              '$totalJobs jobs',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.secondary,
                              ),
                            ),
                            if (showDistance && distance != null) ...[
                              SizedBox(width: 8),
                              Icon(Icons.location_on, color: AppColors.secondary, size: 14),
                              SizedBox(width: 4),
                              Text(
                                '$distance km',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Favorite button
                  if (onFavoriteTap != null)
                    IconButton(
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? Colors.red : AppColors.secondary,
                        size: 20,
                      ),
                      onPressed: onFavoriteTap,
                      padding: EdgeInsets.zero,
                      constraints: BoxConstraints(),
                    ),
                ],
              ),
              SizedBox(height: 12),

              // Divider and footer
              Divider(color: AppColors.border, height: 1),
              SizedBox(height: 12),

              // Footer with action button
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Book button
                  ElevatedButton(
                    onPressed: onBook ?? onTap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    ),
                    child: Text('Book Now'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}