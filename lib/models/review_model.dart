import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final double rating;
  final String comment;
  final DateTime timestamp;
  final String userId;
  final String userName;
  final String userImage;

  Review({
    required this.rating,
    required this.comment,
    required this.timestamp,
    required this.userId,
    required this.userName,
    required this.userImage,
  });

  Map<String, dynamic> toMap() {
    return {
      'rating': rating,
      'comment': comment,
      'timestamp': timestamp,
      'userId': userId,
      'userName': userName,
      'userImage': userImage,
    };
  }

  factory Review.fromMap(Map<String, dynamic> map) {
    return Review(
      rating: map['rating']?.toDouble() ?? 0.0,
      comment: map['comment'] ?? '',
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      userImage: map['userImage'] ?? '',
    );
  }
}
