import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/review_model.dart';

class ReviewService {
  final CollectionReference _reviewRef = FirebaseFirestore.instance.collection('reviews');

  Future<void> addReview(Review review) async {
    await _reviewRef.add(review.toMap());
  }

  Stream<List<Review>> getReviews() {
    return _reviewRef
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) =>
        snapshot.docs.map((doc) => Review.fromMap(doc.data() as Map<String, dynamic>)).toList());
  }
}
