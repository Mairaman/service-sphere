// lib/screens/shared/rating_screen.dart
import 'package:flutter/material.dart';
import 'package:service_sphere/utils/contants.dart';
import '../../utils/colors.dart';

class RatingScreen extends StatefulWidget {
  final String bookingId;
  final String otherUserName;
  final String serviceType;
  final bool isProviderRating; // true if rating provider, false if rating seeker

  const RatingScreen({
    Key? key,
    required this.bookingId,
    required this.otherUserName,
    required this.serviceType,
    this.isProviderRating = true,
  }) : super(key: key);

  @override
  _RatingScreenState createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  double _rating = 0.0;
  final TextEditingController _reviewController = TextEditingController();
  bool _isSubmitting = false;
  final List<String> _quickFeedbackOptions = [
    'Professional',
    'Punctual',
    'Good Quality',
    'Friendly',
    'Affordable',
    'Clean Work',
    'Excellent Service',
    'Would Recommend',
  ];
  List<String> _selectedQuickFeedback = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Rate Service'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppConstants.defaultPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Header
            Icon(
              Icons.star_border,
              size: 60,
              color: AppColors.primary,
            ),
            SizedBox(height: 16),
            Text(
              'Rate ${widget.otherUserName}',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Service: ${widget.serviceType}',
              style: TextStyle(
                fontSize: 16,
                color: AppColors.hint,
              ),
            ),
            SizedBox(height: 32),

            // Star Rating
            Text(
              'Tap to Rate',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _rating = (index + 1).toDouble();
                    });
                  },
                  child: Icon(
                    index < _rating.floor()
                        ? Icons.star
                        : index < _rating
                            ? Icons.star_half
                            : Icons.star_border,
                    size: 48,
                    color: _rating > index ? Colors.amber : AppColors.disabled,
                  ),
                );
              }),
            ),
            SizedBox(height: 8),
            Text(
              _rating == 0
                  ? 'Select rating'
                  : '${_rating.toStringAsFixed(1)} Stars',
              style: TextStyle(
                fontSize: 16,
                color: AppColors.onBackground,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 32),

            // Quick Feedback
            Text(
              'Quick Feedback (Optional)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickFeedbackOptions.map((option) {
                final isSelected = _selectedQuickFeedback.contains(option);
                return ChoiceChip(
                  label: Text(option),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedQuickFeedback.add(option);
                      } else {
                        _selectedQuickFeedback.remove(option);
                      }
                    });
                  },
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : AppColors.onBackground,
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: 32),

            // Detailed Review
            Text(
              'Detailed Review (Optional)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: AppColors.onBackground,
              ),
            ),
            SizedBox(height: 16),
            TextField(
              controller: _reviewController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Share your experience...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                ),
                contentPadding: EdgeInsets.all(16),
              ),
            ),
            SizedBox(height: 32),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: AppConstants.buttonHeight,
              child: ElevatedButton(
                onPressed: _rating == 0 || _isSubmitting ? null : _submitRating,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                  ),
                ),
                child: _isSubmitting
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : Text(
                        'Submit Review',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
            SizedBox(height: 16),
            // Skip Option
            TextButton(
              onPressed: _isSubmitting ? null : _skipRating,
              child: Text(
                'Skip for now',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.hint,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitRating() async {
    setState(() {
      _isSubmitting = true;
    });

    // Simulate API call
    await Future.delayed(Duration(seconds: 2));

    // TODO: Implement actual rating submission to Firestore
    // Use BookingService.addReview() method

    setState(() {
      _isSubmitting = false;
    });

    // Show success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Thank you for your feedback!'),
        backgroundColor: AppColors.success,
      ),
    );

    // Navigate back
    Navigator.pop(context);
  }

  void _skipRating() {
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }
}