import 'package:flutter/material.dart';
import 'package:service_sphere/services/admin_services.dart';
import 'package:service_sphere/models/user_model.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/widgets/admin/admin_bottom_nav_bar.dart';

class UsersListScreen extends StatefulWidget {
  const UsersListScreen({Key? key}) : super(key: key);

  @override
  _UsersListScreenState createState() => _UsersListScreenState();
}

class _UsersListScreenState extends State<UsersListScreen> {
  late Future<List<UserModel>> _usersFuture;
  String _filterType = 'all'; // all, seeker, provider
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  void _loadUsers() {
    setState(() {
      _usersFuture = AdminServices.getAllUsers(
        userType: _filterType == 'all' ? null : _filterType,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Users Management'),
        elevation: 2,
      ),
      body: Column(
        children: [
          // Filter and Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search users...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Filter Chips
                Wrap(
                  spacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('All Users'),
                      selected: _filterType == 'all',
                      onSelected: (_) {
                        setState(() => _filterType = 'all');
                        _loadUsers();
                      },
                    ),
                    FilterChip(
                      label: const Text('Seekers'),
                      selected: _filterType == 'seeker',
                      onSelected: (_) {
                        setState(() => _filterType = 'seeker');
                        _loadUsers();
                      },
                    ),
                    FilterChip(
                      label: const Text('Providers'),
                      selected: _filterType == 'provider',
                      onSelected: (_) {
                        setState(() => _filterType = 'provider');
                        _loadUsers();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Users List
          Expanded(
            child: FutureBuilder<List<UserModel>>(
              future: _usersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
                }

                final users = snapshot.data ?? [];
                final filteredUsers = users.where((user) {
                  return user.fullName
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase()) ||
                      user.email
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase());
                }).toList();

                if (filteredUsers.isEmpty) {
                  return const Center(
                    child: Text('No users found'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredUsers.length,
                  itemBuilder: (context, index) {
                    final user = filteredUsers[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary.withOpacity(0.3),
                          child: Text(
                            user.fullName[0],
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Text(user.fullName),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.email, style: const TextStyle(fontSize: 12)),
                            Text(
                              user.userType == 'seeker' ? '🔍 Seeker' : '👔 Provider',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                        trailing: Wrap(
                          children: [
                            if (user.isVerified)
                              const Icon(Icons.verified, color: Colors.green, size: 20),
                          ],
                        ),
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            '/admin-user-detail',
                            arguments: user.id,
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: AdminBottomNavBar(
        currentRoute: '/admin-users',
      ),
    );
  }
}
