import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:service_sphere/models/service_model.dart';
import 'package:service_sphere/providers/provider_provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/screens/provider/add_service_screen.dart';
import 'package:service_sphere/screens/provider/service_detail_screen.dart';
import 'package:service_sphere/utils/colors.dart';

class ServiceManagementScreen extends StatefulWidget {
  const ServiceManagementScreen({Key? key}) : super(key: key);

  @override
  _ServiceManagementScreenState createState() => _ServiceManagementScreenState();
}

class _ServiceManagementScreenState extends State<ServiceManagementScreen> {
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  void _loadServices() {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final providerProvider = Provider.of<ProviderProvider>(context, listen: false);
    
    if (userProvider.currentUser != null) {
      providerProvider.loadServices(userProvider.currentUser!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('My Services'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddServiceScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadServices,
          ),
        ],
      ),
      body: Consumer<ProviderProvider>(
        builder: (context, providerProvider, child) {
          if (providerProvider.isLoading && providerProvider.services.isEmpty) {
            return Center(child: CircularProgressIndicator());
          }

          if (providerProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error, color: Colors.red, size: 50),
                  SizedBox(height: 16),
                  Text('Error: ${providerProvider.error}'),
                  SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadServices,
                    child: Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (providerProvider.services.isEmpty) {
            return Column(
              children: [
                _buildSearchBar(),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.work_outline, size: 80, color: AppColors.secondary),
                        SizedBox(height: 20),
                        Text(
                          'No Services Added',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.onBackground,
                          ),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Add your first service to start getting jobs',
                          style: TextStyle(color: AppColors.secondary),
                        ),
                        SizedBox(height: 30),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AddServiceScreen(),
                              ),
                            );
                          },
                          child: Text('Add Your First Service'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          // Group services by category and filter by search
          final Map<String, List<ServiceModel>> servicesByCategory = {};
          for (final service in providerProvider.services) {
            // Filter by search query
            if (_searchQuery.isNotEmpty &&
                !service.title.toLowerCase().contains(_searchQuery) &&
                !service.category.toLowerCase().contains(_searchQuery)) {
              continue;
            }

            if (!servicesByCategory.containsKey(service.category)) {
              servicesByCategory[service.category] = [];
            }
            servicesByCategory[service.category]!.add(service);
          }

          final categories = servicesByCategory.keys.toList();

          // Handle no search results
          if (categories.isEmpty && _searchQuery.isNotEmpty) {
            return Column(
              children: [
                _buildSearchBar(),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, color: AppColors.secondary, size: 50),
                        SizedBox(height: 10),
                        Text('No services found for "$_searchQuery"'),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _loadServices(),
            child: Column(
              children: [
                _buildSearchBar(),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: _calculateCrossAxisCount(context),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.9,
                      ),
                      itemCount: categories.length,
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        final categoryServices = servicesByCategory[category]!;
                        return _buildCategoryCard(category, categoryServices);
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddServiceScreen(),
            ),
          );
        },
        backgroundColor: AppColors.primary,
        child: Icon(Icons.add, color: AppColors.onPrimary),
      ),
    );
  }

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
            hintText: 'Search services...',
            hintStyle: TextStyle(color: AppColors.hint),
            prefixIcon: Icon(Icons.search, color: AppColors.primary),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.clear, color: AppColors.secondary),
                    onPressed: () {
                      setState(() {
                        _searchQuery = '';
                      });
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
        ),
      ),
    );
  }

  int _calculateCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 600) {
      return 4;
    } else if (width > 400) {
      return 3;
    } else {
      return 2;
    }
  }

  Widget _buildCategoryCard(String category, List<ServiceModel> services) {
    // Get category icon (you might want to map categories to icons)
    final categoryIcon = _getCategoryIcon(category);
    final activeServices = services.where((s) => s.isActive).length;
    final totalServices = services.length;

    return GestureDetector(
      onTap: () {
        // Show services in this category
        _showCategoryServices(category, services);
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
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.primaryVariant,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Center(
                child: Text(
                  categoryIcon,
                  style: TextStyle(fontSize: 24),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              category,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.onBackground,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    '$totalServices Services',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.onBackground,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '$activeServices Active',
                    style: TextStyle(
                      fontSize: 10,
                      color: activeServices > 0 ? Colors.green : Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'View Services',
              style: TextStyle(
                fontSize: 10,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getCategoryIcon(String category) {
    // Map categories to emojis or icons
    final iconMap = {
      'AC Repair': '❄️',
      'Baby Sitter': '👶',
      'Beauty': '💅',
      'Carpentry': '🪚',
      'Cleaning': '🧹',
      'Electrical': '⚡',
      'Plumbing': '🔧',
      'Painting': '🎨',
      'Gardening': '🌿',
      'Moving': '🚚',
    };
    
    return iconMap[category] ?? '🔧';
  }

  void _showCategoryServices(String category, List<ServiceModel> services) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      category,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.onPrimary,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: AppColors.onPrimary),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: EdgeInsets.all(16),
                  itemCount: services.length,
                  itemBuilder: (context, index) {
                    final service = services[index];
                    return _buildServiceListItem(service);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildServiceListItem(ServiceModel service) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: service.isActive ? AppColors.primary.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
            borderRadius: BorderRadius.circular(25),
          ),
          child: Icon(
            Icons.work,
            color: service.isActive ? AppColors.primary : Colors.grey,
          ),
        ),
        title: Text(
          service.title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.onBackground,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 4),
            Text(service.formattedPrice),
            Row(
              children: [
                Chip(
                  label: Text(
                    service.isActive ? 'Active' : 'Inactive',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white,
                    ),
                  ),
                  backgroundColor: service.isActive ? Colors.green : Colors.grey,
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                ),
                SizedBox(width: 4),
                if (service.images != null && service.images!.isNotEmpty)
                  Chip(
                    label: Text(
                      '${service.images!.length} photos',
                      style: TextStyle(fontSize: 10),
                    ),
                    backgroundColor: Colors.blue.withOpacity(0.1),
                  ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) => _handleMenuSelection(value, service),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, size: 20),
                  SizedBox(width: 8),
                  Text('Edit'),
                ],
              ),
            ),
            PopupMenuItem(
              value: service.isActive ? 'deactivate' : 'activate',
              child: Row(
                children: [
                  Icon(
                    service.isActive ? Icons.pause : Icons.play_arrow,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(service.isActive ? 'Deactivate' : 'Activate'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: Colors.red, size: 20),
                  SizedBox(width: 8),
                  Text('Delete'),
                ],
              ),
            ),
          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ServiceDetailScreen(service: service),
            ),
          );
        },
      ),
    );
  }

  void _handleMenuSelection(String value, ServiceModel service) {
    final providerProvider = Provider.of<ProviderProvider>(context, listen: false);
    
    switch (value) {
      case 'edit':
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddServiceScreen(service: service),
          ),
        );
        break;
      case 'activate':
      case 'deactivate':
        providerProvider.toggleServiceStatus(
          service.id,
          value == 'activate',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Service ${value == 'activate' ? 'activated' : 'deactivated'}'),
            backgroundColor: Colors.green,
          ),
        );
        break;
      case 'delete':
        _showDeleteDialog(service);
        break;
    }
  }

  void _showDeleteDialog(ServiceModel service) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Service'),
        content: Text('Are you sure you want to delete "${service.title}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final providerProvider = Provider.of<ProviderProvider>(context, listen: false);
              final success = await providerProvider.deleteService(service.id);
              
              Navigator.pop(context);
              
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Service deleted successfully'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }
}