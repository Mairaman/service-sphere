import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../seeker/provider_detail_screen.dart';
import '../../utils/colors.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({Key? key}) : super(key: key);

  @override
  _FavoritesScreenState createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  List<Map<String, dynamic>> _favoriteProviders = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final user = _auth.currentUser;
    if (user == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Get user's favorite list
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data() as Map<String, dynamic>;
      final favoriteIds = (userData['favorites'] as List<dynamic>?)?.cast<String>() ?? [];

      if (favoriteIds.isEmpty) {
        setState(() {
          _favoriteProviders = [];
          _isLoading = false;
        });
        return;
      }

      // Fetch favorite providers
      final providersSnapshot = await _firestore
          .collection('providers')
          .where(FieldPath.documentId, whereIn: favoriteIds)
          .get();

      final providers = providersSnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      setState(() {
        _favoriteProviders = providers;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading favorites: $e');
      setState(() {
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('favorites.failed_load_favorites'.tr()),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _removeFromFavorites(String providerId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // Remove from user's favorites list
      await _firestore.collection('users').doc(user.uid).update({
        'favorites': FieldValue.arrayRemove([providerId]),
      });

      // Update local list
      setState(() {
        _favoriteProviders.removeWhere((p) => p['id'] == providerId);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('favorites.removed_from_favorites'.tr()),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${'favorites.failed_remove'.tr()}: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  List<Map<String, dynamic>> get _filteredProviders {
    if (_searchQuery.isEmpty) return _favoriteProviders;
    
    final query = _searchQuery.toLowerCase();
    return _favoriteProviders.where((provider) {
      final name = (provider['name'] ?? provider['fullName'] ?? '').toString().toLowerCase();
      final profession = (provider['profession'] ?? '').toString().toLowerCase();
      final skills = (provider['skills'] as List<dynamic>?)?.join(' ').toLowerCase() ?? '';
      
      return name.contains(query) || 
             profession.contains(query) || 
             skills.contains(query);
    }).toList();
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite_border,
            size: 80,
            color: AppColors.secondary.withOpacity(0.5),
          ),
          SizedBox(height: 20),
          Text(
            'favorites.no_favorite_providers'.tr(),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.onBackground,
            ),
          ),
          SizedBox(height: 12),
          Text(
            'favorites.providers_fav_appear_here'.tr(),
            style: TextStyle(
              color: AppColors.secondary,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Go back to find providers
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            child: Text('favorites.find_providers'.tr()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('favorites.favorite_providers'.tr()),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadFavorites,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'favorites.search_favorites'.tr(),
                  hintStyle: TextStyle(color: AppColors.hint),
                  prefixIcon: Icon(Icons.search, color: AppColors.primary),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),

          // Results Count
          if (!_isLoading && _filteredProviders.isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Text(
                    '${_filteredProviders.length} provider${_filteredProviders.length == 1 ? '' : 's'}',
                    style: TextStyle(
                      color: AppColors.secondary,
                      fontSize: 14,
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    Expanded(
                      child: Text(
                        ' for "$_searchQuery"',
                        style: TextStyle(
                          color: AppColors.secondary,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),

          // Providers List
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _filteredProviders.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadFavorites,
                        child: ListView.separated(
                          padding: EdgeInsets.all(16),
                          itemCount: _filteredProviders.length,
                          separatorBuilder: (context, index) => SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final provider = _filteredProviders[index];
                            return _buildProviderCard(provider);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderCard(Map<String, dynamic> provider) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            // Header with remove button
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProviderDetailScreen(provider: provider),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        // Avatar
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(30),
                            image: provider['profilePicture'] != null
                                ? DecorationImage(
                                    image: NetworkImage(provider['profilePicture']),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: provider['profilePicture'] == null
                              ? Icon(Icons.person, color: AppColors.primary, size: 30)
                              : null,
                        ),
                        SizedBox(width: 12),
                        
                        // Name and Profession
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      provider['name'] ?? provider['fullName'] ?? 'booking.provider'.tr(),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.onBackground,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (provider['isVerified'] == true)
                                    Icon(Icons.verified, color: AppColors.primary, size: 16),
                                ],
                              ),
                              SizedBox(height: 4),
                              Text(
                                provider['profession'] ?? 'booking.provider'.tr(),
                                style: TextStyle(
                                  color: AppColors.secondary,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.star, color: Colors.amber, size: 16),
                                  SizedBox(width: 4),
                                  Text(
                                    '${(provider['rating'] ?? 0).toStringAsFixed(1)}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.onBackground,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.work, color: AppColors.secondary, size: 14),
                                  SizedBox(width: 4),
                                  Text(
                                    '${provider['totalJobs'] ?? 0} ${'seeker.jobs_count'.tr()}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.secondary,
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
                ),
                
                // Remove button
                IconButton(
                  icon: Icon(Icons.favorite, color: Colors.red),
                  onPressed: () {
                    _removeFromFavorites(provider['id']);
                  },
                ),
              ],
            ),

            // Divider
            SizedBox(height: 12),
            Divider(color: AppColors.border, height: 1),
            SizedBox(height: 12),

            // Skills and Actions
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Skills
                if ((provider['skills'] as List<dynamic>?)?.isNotEmpty ?? false)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text(
                          'common.skills'.tr() + ':',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: (provider['skills'] as List<dynamic>)
                            .take(3)
                            .map((skill) {
                          return Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              skill.toString(),
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.primary,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      SizedBox(height: 12),
                    ],
                  ),

                // Price and Action Buttons
                Row(
                  children: [
                    // Price
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'favorites.starting_from'.tr(),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.secondary,
                          ),
                        ),
                        Text(
                          'Rs ${provider['hourlyRate'] ?? 500}${ 'pricing.per_hour'.tr()}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    
                    Spacer(),
                    
                    // Action Buttons
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: () {
                            _removeFromFavorites(provider['id']);
                          },
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            side: BorderSide(color: Colors.red),
                          ),
                          child: Text(
                            'favorites.remove'.tr(),
                            style: TextStyle(color: Colors.red, fontSize: 12),
                          ),
                        ),
                        SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ProviderDetailScreen(provider: provider),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.onPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text('favorites.view'.tr(), style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}