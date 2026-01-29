// lib/screens/seeker/reviews_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:service_sphere/models/booking_model.dart';

class ReviewsScreen extends StatefulWidget {
  final Map<String, dynamic>? provider;
  final BookingModel? booking;

  const ReviewsScreen({Key? key, this.provider, this.booking}) : super(key: key);

  @override
  _ReviewsScreenState createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  List<Map<String, dynamic>> _reviews = [];
  List<BookingModel> _completedBookings = [];
  bool _isLoading = true;
  bool _isWritingReview = false;
  int _selectedRating = 5;
  final TextEditingController _reviewController = TextEditingController();
  BookingModel? _selectedBooking;

  @override
  void initState() {
    super.initState();
    if (widget.provider != null) {
      _loadProviderReviews();
    } else if (widget.booking != null) {
      _loadBookingForReview();
    } else {
      _loadMyReviews();
    }
  }

  Future<void> _loadProviderReviews() async {
    try {
      final snapshot = await _firestore
          .collection('bookings')
          .where('providerId', isEqualTo: widget.provider!['id'])
          .where('rating', isGreaterThan: 0)
          .orderBy('reviewedAt', descending: true)
          .limit(20)
          .get();

      setState(() {
        _reviews = snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'seekerName': data['seekerName'],
            'rating': data['rating'],
            'review': data['review'],
            'date': (data['reviewedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
            'serviceType': data['serviceType'],
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading reviews: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMyReviews() async {
    if (_auth.currentUser == null) return;

    setState(() => _isLoading = true);

    try {
      // Load reviews I've given
      final reviewsSnapshot = await _firestore
          .collection('bookings')
          .where('seekerId', isEqualTo: _auth.currentUser!.uid)
          .where('rating', isGreaterThan: 0)
          .orderBy('reviewedAt', descending: true)
          .get();

      setState(() {
        _reviews = reviewsSnapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'providerName': data['providerName'],
            'rating': data['rating'],
            'review': data['review'],
            'date': (data['reviewedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
            'serviceType': data['serviceType'],
          };
        }).toList();
      });

      // Load completed bookings without reviews
      final bookingsSnapshot = await _firestore
          .collection('bookings')
          .where('seekerId', isEqualTo: _auth.currentUser!.uid)
          .where('status', isEqualTo: 'completed')
          .where('rating', isEqualTo: 0)
          .orderBy('bookingDate', descending: true)
          .get();

      setState(() {
        _completedBookings = bookingsSnapshot.docs
            .map((doc) => BookingModel.fromFirestore(doc))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading my reviews: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadBookingForReview() async {
    setState(() {
      _selectedBooking = widget.booking;
      _isLoading = false;
      _isWritingReview = true;
    });
  }

  Future<void> _submitReview() async {
    if (_reviewController.text.isEmpty || _selectedBooking == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please write a review')),
      );
      return;
    }

    try {
      setState(() => _isLoading = true);

      await _firestore
          .collection('bookings')
          .doc(_selectedBooking!.id)
          .update({
            'rating': _selectedRating.toDouble(),
            'review': _reviewController.text,
            'reviewedAt': Timestamp.now(),
          });

      // Update provider's average rating
      final providerRef = _firestore.collection('providers').doc(_selectedBooking!.providerId);
      final providerDoc = await providerRef.get();
      if (providerDoc.exists) {
        final providerData = providerDoc.data() as Map<String, dynamic>;
        final currentRating = providerData['rating'] ?? 0.0;
        final _ = providerData['totalJobs'] ?? 0;
        final totalReviews = providerData['totalReviews'] ?? 0;
        
        final newTotalReviews = totalReviews + 1;
        final newAverage = ((currentRating * totalReviews) + _selectedRating) / newTotalReviews;
        
        await providerRef.update({
          'rating': newAverage,
          'totalReviews': newTotalReviews,
          'updatedAt': Timestamp.now(),
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Review submitted successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      print('Error submitting review: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to submit review: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildWriteReviewForm() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text(
            'Write a Review',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.onBackground,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Share your experience with ${_selectedBooking?.providerName ?? 'the provider'}',
            style: TextStyle(color: AppColors.secondary),
          ),
          SizedBox(height: 24),

          // Rating Stars
          Text('Your Rating', style: TextStyle(fontWeight: FontWeight.w600)),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              return IconButton(
                icon: Icon(
                  index < _selectedRating ? Icons.star : Icons.star_border,
                  size: 40,
                  color: Colors.amber,
                ),
                onPressed: () {
                  setState(() {
                    _selectedRating = index + 1;
                  });
                },
              );
            }),
          ),
          SizedBox(height: 16),
          Text(
            '$_selectedRating out of 5 stars',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 32),

          // Review Text
          Text('Your Review', style: TextStyle(fontWeight: FontWeight.w600)),
          SizedBox(height: 8),
          TextField(
            controller: _reviewController,
            maxLines: 6,
            decoration: InputDecoration(
              hintText: 'Tell us about your experience...',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: AppColors.surface,
            ),
          ),
          SizedBox(height: 24),

          // Booking Details
          if (_selectedBooking != null)
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Booking Details', style: TextStyle(fontWeight: FontWeight.w600)),
                    SizedBox(height: 8),
                    Text('Service: ${_selectedBooking!.serviceType}'),
                    Text('Date: ${_selectedBooking!.formattedDate}'),
                    Text('Provider: ${_selectedBooking!.providerName}'),
                  ],
                ),
              ),
            ),

          SizedBox(height: 32),

          // Submit Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submitReview,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? CircularProgressIndicator(color: Colors.white)
                  : Text(
                      'Submit Review',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.onPrimary,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewItem(Map<String, dynamic> review) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Review Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    review['seekerName'] ?? review['providerName'] ?? 'User',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.onBackground,
                    ),
                  ),
                ),
                Text(
                  '${review['date'].toString().split(' ')[0]}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
            SizedBox(height: 8),

            // Stars
            Row(
              children: [
                ...List.generate(5, (index) {
                  return Icon(
                    index < (review['rating'] as double).round()
                        ? Icons.star
                        : Icons.star_border,
                    size: 16,
                    color: Colors.amber,
                  );
                }),
                SizedBox(width: 8),
                Text(
                  '${review['rating']}',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            SizedBox(height: 8),

            // Review Text
            if (review['review'] != null && review['review'].toString().isNotEmpty)
              Text(
                review['review'].toString(),
                style: TextStyle(color: AppColors.onBackground),
              ),

            // Service Type
            if (review['serviceType'] != null)
              Container(
                margin: EdgeInsets.only(top: 8),
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  review['serviceType'].toString(),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedBookingItem(BookingModel booking) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(Icons.work, color: AppColors.primary),
        title: Text(booking.serviceType),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Provider: ${booking.providerName}'),
            Text('Date: ${booking.formattedDate}'),
          ],
        ),
        trailing: ElevatedButton(
          onPressed: () {
            setState(() {
              _selectedBooking = booking;
              _isWritingReview = true;
            });
          },
          child: Text('Review'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: widget.provider != null
            ? Text('Reviews for ${widget.provider!['name']}')
            : widget.booking != null
                ? Text('Write Review')
                : Text('My Reviews'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
      ),
      body: _isWritingReview
          ? _buildWriteReviewForm()
          : _isLoading
              ? Center(child: CircularProgressIndicator())
              : _reviews.isEmpty && _completedBookings.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.reviews, size: 64, color: AppColors.secondary),
                          SizedBox(height: 16),
                          Text(
                            widget.provider != null
                                ? 'No reviews yet'
                                : 'No reviews to show',
                            style: TextStyle(
                              fontSize: 18,
                              color: AppColors.onBackground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            widget.provider != null
                                ? 'Be the first to review this provider'
                                : 'Complete a booking to leave a review',
                            style: TextStyle(color: AppColors.secondary),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Pending Reviews Section
                          if (_completedBookings.isNotEmpty && widget.provider == null)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pending Reviews',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.onBackground,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Review your completed bookings',
                                  style: TextStyle(color: AppColors.secondary),
                                ),
                                SizedBox(height: 12),
                                ..._completedBookings.map(_buildCompletedBookingItem).toList(),
                                SizedBox(height: 24),
                                Divider(),
                                SizedBox(height: 16),
                              ],
                            ),

                          // Reviews List
                          Text(
                            widget.provider != null
                                ? 'All Reviews (${_reviews.length})'
                                : 'My Reviews (${_reviews.length})',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.onBackground,
                            ),
                          ),
                          SizedBox(height: 16),
                          ..._reviews.map((review) => _buildReviewItem(review)).toList(),
                        ],
                      ),
                    ),
    );
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }
}