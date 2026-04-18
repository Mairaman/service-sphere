import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'provider_detail_screen.dart';
import 'favorites_screen.dart';
import 'booking/booking_history_screen.dart';
import '../../utils/colors.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/user_model.dart';
import '../../widgets/bottom_nav_bar.dart';
import 'payment_history_screen.dart';
import 'edit_profile_screen.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/theme_settings_widget.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text('Profile'),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person_off, size: 64, color: AppColors.secondary),
              SizedBox(height: 16),
              Text(
                'Not signed in',
                style: TextStyle(fontSize: 18, color: AppColors.onBackground),
              ),
              SizedBox(height: 8),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context, '/welcome', (route) => false);
                },
                child: Text('Go to Login'),
              ),
            ],
          ),
        ),
      );
    }

    // First try to fetch from seekers collection, fallback to users collection
    return FutureBuilder<DocumentSnapshot>(
      future: _fetchUserProfile(uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              title: Text('Profile'),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error, color: Colors.red, size: 64),
                  SizedBox(height: 16),
                  Text(
                    'Error loading profile',
                    style: TextStyle(
                      fontSize: 18,
                      color: AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () {
                      // Retry logic if needed
                    },
                    child: Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              title: Text('Profile'),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
            ),
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              title: Text('Profile'),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.person_search, size: 64, color: AppColors.secondary),
                  SizedBox(height: 16),
                  Text(
                    'User data not found',
                    style: TextStyle(
                      fontSize: 18,
                      color: AppColors.onBackground,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final doc = snapshot.data!;
        final user = doc.data() as Map<String, dynamic>;
        user['id'] = doc.id;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text('Profile'),
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            elevation: 0,
            actions: [
              IconButton(
                icon: Icon(Icons.settings),
                onPressed: () {
                  _showSettingsDialog(context);
                },
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                // Profile Header
                _buildProfileHeader(doc),
                SizedBox(height: 24),

                // Quick Act

                // User Stats
                _buildStatsRow(uid, user),
                SizedBox(height: 12),

                // Favorites
                _buildFavoritesSection(context, uid),
                SizedBox(height: 16),

                // My Bookings
                _buildBookingsSection(uid),
                SizedBox(height: 24),

                // Menu Items
                _buildMenuItems(context),
              ],
            ),
          ),
          bottomNavigationBar: BottomNavBar(currentIndex: 3),
        );
      },
    );
  }

  Widget _buildProfileHeader(DocumentSnapshot doc) {
    final userModel = UserModel.fromFirestore(doc);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.primary.withOpacity(0.1),
              backgroundImage: userModel.hasProfilePicture
                  ? NetworkImage(userModel.profilePicture!)
                  : null,
              child: !userModel.hasProfilePicture
                  ? Icon(
                      Icons.person,
                      size: 40,
                      color: AppColors.primary,
                    )
                  : null,
            ),
            SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userModel.fullName,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    userModel.email,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.secondary,
                    ),
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.phone, color: AppColors.primary, size: 16),
                      SizedBox(width: 4),
                      Text(
                        userModel.phone,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.onBackground,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 16),
                      SizedBox(width: 4),
                      Text(
                        '${userModel.rating.toStringAsFixed(1)} • ${userModel.totalJobs} jobs',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.onBackground,
                        ),
                      ),
                    ],
                  ),

                  // Show location if available
                  if (userModel.latitude != null && userModel.longitude != null)
                    Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Icon(Icons.location_on, color: AppColors.secondary, size: 14),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              userModel.formattedLocation ?? userModel.address ?? 'Location',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.onBackground,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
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

  

  Widget _buildActionItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(
                icon,
                color: AppColors.primary,
                size: 24,
              ),
              SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.onBackground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItems(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _buildMenuItem(
            icon: Icons.edit,
            title: 'Edit Profile',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => EditProfileScreen()),
              );
            },
          ),
          _buildMenuItem(
            icon: Icons.notifications,
            title: 'Notifications',
            onTap: () {
              _showComingSoon('Notifications');
            },
          ),
          _buildMenuItem(
            icon: Icons.security,
            title: 'Privacy & Security',
            onTap: () {
              _showComingSoon('Privacy & Security');
            },
          ),
          _buildMenuItem(
            icon: Icons.help,
            title: 'Help & Support',
            onTap: () {
              _showComingSoon('Help & Support');
            },
          ),
          _buildMenuItem(
            icon: Icons.info,
            title: 'About',
            onTap: () {
              _showComingSoon('About');
            },
          ),
          _buildMenuItem(
            icon: Icons.logout,
            title: 'Logout',
            onTap: () {
              _showLogoutDialog(context);
            },
            isLogout: true,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isLogout = false,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isLogout ? Colors.red : AppColors.primary,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isLogout ? Colors.red : AppColors.onBackground,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: isLogout ? Colors.red : AppColors.secondary,
      ),
      onTap: onTap,
    );
  }

  Widget _buildStatsRow(String uid, Map<String, dynamic> user) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('seekerId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        final bookings = snapshot.data?.docs ?? [];
        final totalBookings = bookings.length;
        
        // Calculate total spent
        double totalSpent = 0.0;
        for (var doc in bookings) {
          final data = doc.data() as Map<String, dynamic>;
          if (data['status'] == 'completed' && data['totalAmount'] != null) {
            totalSpent += (data['totalAmount'] as num).toDouble();
          }
        }

        // Get favorites count from user document
        final favorites = (user['favorites'] as List<dynamic>?)?.length ?? 0;

        return Row(
          children: [
            Expanded(
              child: _buildStatCard(
                'Bookings',
                '$totalBookings',
                Icons.history,
                AppColors.primary,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Spent',
                'Rs ${totalSpent.toStringAsFixed(0)}',
                Icons.attach_money,
                Colors.green,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                'Favorites',
                '$favorites',
                Icons.favorite,
                Colors.red,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: AppColors.secondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFavoritesSection(BuildContext context, String uid) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .snapshots(),
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return SizedBox();
        }

        final userData = userSnapshot.data!.data() as Map<String, dynamic>;
        final favoriteIds = (userData['favorites'] as List<dynamic>?)?.cast<String>() ?? [];

        if (favoriteIds.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Favorite Providers',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onBackground,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'No favorite providers yet',
                  style: TextStyle(color: AppColors.secondary),
                ),
              ],
            ),
          );
        }

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('providers')
              .where(FieldPath.documentId, whereIn: favoriteIds.take(10).toList())
              .snapshots(),
          builder: (context, providersSnapshot) {
            if (!providersSnapshot.hasData) {
              return SizedBox(height: 110);
            }

            final providers = providersSnapshot.data!.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              data['id'] = doc.id;
              return data;
            }).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Favorite Providers',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 110,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    itemBuilder: (context, index) {
                      final provider = providers[index];
                      return _buildFavoriteItem(context, provider);
                    },
                    separatorBuilder: (_, __) => SizedBox(width: 12),
                    itemCount: providers.length,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildFavoriteItem(BuildContext context, Map<String, dynamic> provider) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProviderDetailScreen(provider: provider),
          ),
        );
      },
      child: Container(
        width: 200,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        padding: EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(28),
                image: provider['profilePicture'] != null
                    ? DecorationImage(
                        image: NetworkImage(provider['profilePicture']),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: provider['profilePicture'] == null
                  ? Icon(Icons.person, color: AppColors.primary)
                  : null,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    provider['fullName'] ?? provider['name'] ?? 'Provider',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    provider['profession'] ?? 'Service Provider',
                    style: TextStyle(color: AppColors.secondary, fontSize: 12),
                  ),
                  SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.star, size: 12, color: Colors.amber),
                      SizedBox(width: 4),
                      Text(
                        '${(provider['rating'] ?? 0.0).toStringAsFixed(1)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onBackground,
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

  Widget _buildBookingsSection(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('seekerId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return SizedBox();
        }

        final bookings = snapshot.data!.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          data['id'] = doc.id;
          return data;
        }).toList();

        if (bookings.isEmpty) {
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recent Bookings',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onBackground,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'No bookings yet',
                  style: TextStyle(color: AppColors.secondary),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Recent Bookings',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.onBackground,
                ),
              ),
            ),
            ...bookings.map((booking) => _buildBookingItem(booking)).toList(),
          ],
        );
      },
    );
  }

  Widget _buildBookingItem(Map<String, dynamic> booking) {
    // Format date
    String formattedDate = 'N/A';
    if (booking['bookingDate'] != null) {
      final date = (booking['bookingDate'] as Timestamp).toDate();
      formattedDate = '${date.day}/${date.month}/${date.year}';
    } else if (booking['createdAt'] != null) {
      final date = (booking['createdAt'] as Timestamp).toDate();
      formattedDate = '${date.day}/${date.month}/${date.year}';
    }

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: _getStatusColor(booking['status']).withOpacity(0.1),
            borderRadius: BorderRadius.circular(25),
          ),
          child: Icon(
            Icons.calendar_today,
            color: _getStatusColor(booking['status']),
          ),
        ),
        title: Text(
          booking['serviceType'] ?? 'Service',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 4),
            Text(
              '${booking['providerName'] ?? 'Provider'} • $formattedDate',
              style: TextStyle(fontSize: 12),
            ),
            if (booking['totalAmount'] != null)
              Text(
                'Rs ${booking['totalAmount']}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
          ],
        ),
        trailing: Chip(
          label: Text(
            (booking['status'] ?? 'pending').toString().toUpperCase(),
            style: TextStyle(fontSize: 10, color: Colors.white),
          ),
          backgroundColor: _getStatusColor(booking['status']),
        ),
        onTap: () {
          // Show booking details
          _showBookingDetails(booking);
        },
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'confirmed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'completed':
        return Colors.blue;
      case 'cancelled':
        return Colors.red;
      default:
        return AppColors.primary;
    }
  }

  void _showBookingDetails(Map<String, dynamic> booking) {
    // You can implement a dialog or navigate to booking details screen
    print('Booking details: $booking');
  }

  void _showComingSoon(String feature) {
    // We need BuildContext for SnackBar
    // This will be called from widgets that have context
    print('$feature - Coming Soon!');
  }

  void _showSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'Settings',
          style: TextStyle(
            color: AppColors.onBackground,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ThemeSettingsWidget(),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Close',
              style: TextStyle(color: AppColors.secondary),
            ),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'Logout',
          style: TextStyle(
            color: AppColors.onBackground,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: AppColors.onBackground),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: AppColors.secondary),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await FirebaseAuth.instance.signOut();
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/welcome',
                  (route) => false,
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Logout failed: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: Text(
              'Logout',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  /// Fetches user profile from seekers collection with fallback to users collection
  static Future<DocumentSnapshot> _fetchUserProfile(String uid) async {
    final firestore = FirebaseFirestore.instance;
    
    try {
      // First, try to fetch from seekers collection (primary source)
      final seekerDoc = await firestore.collection('seekers').doc(uid).get();
      if (seekerDoc.exists) {
        print('✅ Seeker profile found in seekers collection');
        return seekerDoc;
      } else {
        print('⚠️ Seeker profile not found in seekers collection, falling back to users collection');
      }
    } catch (e) {
      print('❌ Error fetching from seekers collection: $e');
    }
    
    try {
      // Fallback to users collection
      final userDoc = await firestore.collection('users').doc(uid).get();
      if (userDoc.exists) {
        print('✅ User profile found in users collection');
        return userDoc;
      } else {
        print('❌ User profile not found in either collection');
        throw Exception('User profile not found');
      }
    } catch (e) {
      print('❌ Error fetching from users collection: $e');
      rethrow;
    }
  }
}