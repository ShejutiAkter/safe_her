import 'package:flutter/material.dart';
import '../../models/review_model.dart';
import '../../services/review_service.dart';
import 'rating_bar_widget.dart';
import '../../models/user_model.dart'; // Your existing user model

class ReviewForm extends StatefulWidget {
  final User currentUser;

  const ReviewForm({super.key, required this.currentUser});

  @override
  State<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  final TextEditingController _commentController = TextEditingController();
  int _rating = 0;
  final ReviewService _reviewService = ReviewService();

  void _submitReview() async {
    if (_rating == 0 || _commentController.text.trim().isEmpty) return;

    final review = Review(
      rating: _rating.toDouble(),
      comment: _commentController.text.trim(),
      timestamp: DateTime.now(),
      userId: widget.currentUser.id,
      userName: widget.currentUser.name ?? 'Anonymous',
      userImage: widget.currentUser.profileImage ?? '',
    );

    await _reviewService.addReview(review);
    _commentController.clear();
    setState(() => _rating = 0);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        StarRatingBar(
          rating: _rating,
          onRatingChanged: (value) => setState(() => _rating = value),
        ),
        TextField(
          controller: _commentController,
          decoration: const InputDecoration(
            labelText: 'Write your comment...',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _submitReview,
          child: const Text('Submit Review'),
        ),
      ],
    );
  }
}
