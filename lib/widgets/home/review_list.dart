import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/review_model.dart';
import '../../screens/review_details_screen.dart';
import '../../services/review_service.dart';

class ReviewList extends StatelessWidget {
  final ReviewService _reviewService = ReviewService();
  final int? limit;

  ReviewList({Key? key, this.limit}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Review>>(
      stream: _reviewService.getReviews(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const CircularProgressIndicator();
        if (!snapshot.hasData || snapshot.data!.isEmpty) return const Text('No reviews yet.');

        final allReviews = snapshot.data!;
        final reviews = (limit != null && limit! < allReviews.length)
            ? allReviews.sublist(0, limit!)
            : allReviews;

        final avgRating = allReviews.map((e) => e.rating).reduce((a, b) => a + b) / allReviews.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '⭐ Average Rating: ${avgRating.toStringAsFixed(1)} / 5.0',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...reviews.map((review) {
              return GestureDetector(
                onTap: (){
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FullReviewScreen(review: review),
                    ),
                  );
                },
                child: Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundImage: review.userImage.isNotEmpty
                          ? NetworkImage(review.userImage)
                          : const AssetImage('assets/default_avatar.png') as ImageProvider,
                    ),
                    title: Row(
                      children: [
                        Text(review.userName, style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        ...List.generate(
                          5,
                              (i) => Icon(
                            i < review.rating ? Icons.star : Icons.star_border,
                            size: 18,
                            color: Colors.amber,
                          ),
                        ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          review.comment,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14),
                        ),

                        Text(
                          DateFormat('dd MMM yyyy, hh:mm a').format(review.timestamp),
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
