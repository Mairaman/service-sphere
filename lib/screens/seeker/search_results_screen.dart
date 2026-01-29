// lib/screens/seeker/search_results_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:service_sphere/utils/routes.dart';
import '../../widgets/provider_card.dart';
import '../../utils/colors.dart';
import 'booking/booking_confirmation_screen.dart';
import '../../services/firestore_paths.dart';
import '../../services/location_service.dart';

class SearchResultsScreen extends StatefulWidget {
  final String searchQuery;
  final String? serviceCategory;

  const SearchResultsScreen({
    Key? key,
    required this.searchQuery,
    this.serviceCategory,
  }) : super(key: key);

  @override
  _SearchResultsScreenState createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LocationService _locationService = LocationService();

  List<Map<String, dynamic>> _providers = [];
  bool _isLoading = true;
  bool _hasError = false;
  Position? _currentPosition;
  String _sortBy = 'rating'; // rating, distance, price
  String _filterAvailability = 'all'; // all, available, verified
  double _maxDistance = 50.0; // km
  double _maxPrice = 5000.0;

  @override
  void initState() {
    super.initState();
    _loadCurrentLocation();
    _searchProviders();
  }

  Future<void> _loadCurrentLocation() async {
    final position = await _locationService.getCurrentPosition();
    if (position != null) {
      setState(() {
        _currentPosition = position;
      });
    }
  }

  Future<void> _searchProviders() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      Query query = _firestore.collection(FirestorePaths.providers);

      // Apply search filters
      if (widget.searchQuery.isNotEmpty) {
        // TODO: Implement full-text search or tag-based search
        // For now, we'll filter in memory
      }

      if (widget.serviceCategory != null &&
          widget.serviceCategory!.isNotEmpty) {
        query = query.where('category', isEqualTo: widget.serviceCategory);
      }

      if (_filterAvailability == 'available') {
        query = query.where('isAvailable', isEqualTo: true);
      } else if (_filterAvailability == 'verified') {
        query = query.where('isVerified', isEqualTo: true);
      }

      final snapshot = await query.get();

      List<Map<String, dynamic>> providers = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?; // Add explicit cast

        if (data == null) {
          return {
            'id': doc.id,
            'name': 'Provider',
            'category': 'Service Provider',
            'rating': 0.0,
            'totalJobs': 0,
            'profilePicture': null,
            'isVerified': false,
            'startingPrice': 500,
            'distance': 0.0,
            'latitude': null,
            'longitude': null,
            'isAvailable': true,
            'skills': [],
            'serviceDescription': null,
          };
        }

        // Calculate distance if location is available
        double distance = 0.0;
        if (_currentPosition != null &&
            data['latitude'] != null &&
            data['longitude'] != null) {
          distance = LocationService.calculateDistance(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
            (data['latitude'] as num).toDouble(),
            (data['longitude'] as num).toDouble(),
          );
        }

        return {
          'id': doc.id,
          'name': data['fullName'] ?? data['name'] ?? 'Provider',
          'category': data['category'] ?? data['profession'] ?? 'Service Provider',
          'rating': (data['rating'] ?? 0).toDouble(),
          'totalJobs': data['totalJobs'] ?? 0,
          'profilePicture': data['profilePicture'],
          'isVerified': data['isVerified'] ?? false,
          'startingPrice': data['hourlyRate'] ?? 500,
          'distance': distance,
          'latitude': data['latitude'],
          'longitude': data['longitude'],
          'isAvailable': data['isAvailable'] ?? true,
          'skills': List<String>.from(data['skills'] ?? []),
          'serviceDescription': data['serviceDescription'],
        };
      }).toList();

      // Apply additional filters in memory
      providers = _applyInMemoryFilters(providers);

      // Sort providers
      providers = _sortProviders(providers);

      setState(() {
        _providers = providers;
        _isLoading = false;
      });
    } catch (e) {
      print('Error searching providers: $e');
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _applyInMemoryFilters(
    List<Map<String, dynamic>> providers,
  ) {
    return providers.where((provider) {
      // Filter by distance
      if (_maxDistance > 0 && provider['distance'] > _maxDistance) {
        return false;
      }

      // Filter by price
      if (provider['startingPrice'] > _maxPrice) {
        return false;
      }

      // Filter by search query
      if (widget.searchQuery.isNotEmpty) {
        final query = widget.searchQuery.toLowerCase();
        final name = provider['name'].toString().toLowerCase();
        final category = provider['category'].toString().toLowerCase();
        final skills = (provider['skills'] as List<String>)
            .join(' ')
            .toLowerCase();
        final description =
            provider['serviceDescription']?.toString().toLowerCase() ?? '';

        if (!name.contains(query) &&
            !category.contains(query) &&
            !skills.contains(query) &&
            !description.contains(query)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  List<Map<String, dynamic>> _sortProviders(
    List<Map<String, dynamic>> providers,
  ) {
    switch (_sortBy) {
      case 'rating':
        providers.sort((a, b) => b['rating'].compareTo(a['rating']));
        break;
      case 'distance':
        providers.sort((a, b) => a['distance'].compareTo(b['distance']));
        break;
      case 'price':
        providers.sort(
          (a, b) => a['startingPrice'].compareTo(b['startingPrice']),
        );
        break;
    }
    return providers;
  }

  void _showFiltersDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return Container(
            padding: EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Filter Results',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                Divider(),

                // Sort By
                ListTile(
                  title: Text('Sort By'),
                  trailing: DropdownButton<String>(
                    value: _sortBy,
                    onChanged: (newValue) {
                      setState(() {
                        _sortBy = newValue!;
                      });
                    },
                    items: [
                      DropdownMenuItem(value: 'rating', child: Text('Rating')),
                      DropdownMenuItem(
                        value: 'distance',
                        child: Text('Distance'),
                      ),
                      DropdownMenuItem(value: 'price', child: Text('Price')),
                    ],
                  ),
                ),

                // Availability Filter
                ListTile(
                  title: Text('Availability'),
                  trailing: DropdownButton<String>(
                    value: _filterAvailability,
                    onChanged: (newValue) {
                      setState(() {
                        _filterAvailability = newValue!;
                      });
                    },
                    items: [
                      DropdownMenuItem(
                        value: 'all',
                        child: Text('All Providers'),
                      ),
                      DropdownMenuItem(
                        value: 'available',
                        child: Text('Available Now'),
                      ),
                      DropdownMenuItem(
                        value: 'verified',
                        child: Text('Verified Only'),
                      ),
                    ],
                  ),
                ),

                // Max Distance
                ListTile(
                  title: Text('Max Distance: ${_maxDistance.toInt()} km'),
                  subtitle: Slider(
                    value: _maxDistance,
                    min: 1,
                    max: 100,
                    divisions: 20,
                    onChanged: (value) {
                      setState(() {
                        _maxDistance = value;
                      });
                    },
                  ),
                ),

                // Max Price
                ListTile(
                  title: Text('Max Price: Rs ${_maxPrice.toInt()}'),
                  subtitle: Slider(
                    value: _maxPrice,
                    min: 100,
                    max: 10000,
                    divisions: 20,
                    onChanged: (value) {
                      setState(() {
                        _maxPrice = value;
                      });
                    },
                  ),
                ),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: Text('Cancel'),
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _searchProviders();
                        },
                        child: Text('Apply Filters'),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }

  void _navigateToProviderDetail(Map<String, dynamic> provider) {
    Navigator.pushNamed(
      context,
      RouteNames.providerDetail,
      arguments: {'provider': provider},
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Search Results'),
            if (widget.searchQuery.isNotEmpty)
              Text(
                '"${widget.searchQuery}"',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.filter_list),
            onPressed: _showFiltersDialog,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _hasError
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 60, color: Colors.red),
                  SizedBox(height: 16),
                  Text('Error loading results', style: TextStyle(fontSize: 18)),
                  SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: _searchProviders,
                    child: Text('Retry'),
                  ),
                ],
              ),
            )
          : _providers.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off, size: 80, color: Colors.grey[400]),
                  SizedBox(height: 16),
                  Text(
                    'No results found',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[600],
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    widget.searchQuery.isNotEmpty
                        ? 'Try different keywords'
                        : 'No providers available',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                  SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: Text('Go Back'),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Results Count
                Container(
                  padding: EdgeInsets.all(16),
                  color: AppColors.background,
                  child: Row(
                    children: [
                      Text(
                        '${_providers.length} providers found',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.hint,
                        ),
                      ),
                      Spacer(),
                      Chip(
                        label: Text('Sort: ${_sortBy.capitalize()}'),
                        backgroundColor: AppColors.primary.withOpacity(
                          0.1,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 0),

                // Providers List
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _searchProviders,
                    child: ListView.separated(
                      padding: EdgeInsets.all(16),
                      itemCount: _providers.length,
                      separatorBuilder: (context, index) =>
                          SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final provider = _providers[index];
                        return ProviderCard(
                          provider: provider,
                          onView: () => _navigateToProviderDetail(provider),
                          onBook: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => BookingConfirmationScreen(
                                  provider: provider,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

extension StringExtension on String {
  String capitalize() {
    if (isEmpty) return this;
    return this[0].toUpperCase() + substring(1);
  }
}
