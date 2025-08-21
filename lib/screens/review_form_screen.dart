import 'package:flutter/material.dart';
import '../../models/user_model.dart';
import '../../models/review_model.dart';
import '../../services/review_service.dart';
import '../widgets/home/rating_bar_widget.dart';

class ReviewFormScreen extends StatefulWidget {
  final User currentUser;

  const ReviewFormScreen({super.key, required this.currentUser});

  @override
  State<ReviewFormScreen> createState() => _ReviewFormScreenState();
}

class _ReviewFormScreenState extends State<ReviewFormScreen> {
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
    if (mounted) {
      Navigator.pop(context); // ✅ Pops the screen
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Write a Review")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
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
        ),
      ),
    );
  }
}
