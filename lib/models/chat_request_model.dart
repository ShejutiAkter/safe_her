import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRequest {
  final String id;
  final String senderId;
  final String receiverId;
  final String senderName;
  final String senderImage;
  final String status; // 'pending', 'accepted', 'rejected'
  final DateTime timestamp;

  ChatRequest({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.senderName,
    required this.senderImage,
    required this.status,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'senderId': senderId,
      'receiverId': receiverId,
      'senderName': senderName,
      'senderImage': senderImage,
      'status': status,
      'timestamp': timestamp,
    };
  }

  factory ChatRequest.fromMap(Map<String, dynamic> map) {
    return ChatRequest(
      id: map['id'] ?? '',
      senderId: map['senderId'] ?? '',
      receiverId: map['receiverId'] ?? '',
      senderName: map['senderName'] ?? '',
      senderImage: map['senderImage'] ?? '',
      status: map['status'] ?? 'pending',
      timestamp: (map['timestamp'] as Timestamp).toDate(),
    );
  }
}
