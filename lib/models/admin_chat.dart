import 'package:cloud_firestore/cloud_firestore.dart';

class AdminChat {
  final String userId;
  final String lastMessage;
  final String lastMessageType;
  final DateTime lastMessageTimestamp;
  final String lastMessageSenderId;
  final int unreadCount;
  final DateTime updatedAt;

  AdminChat({
    required this.userId,
    required this.lastMessage,
    required this.lastMessageType,
    required this.lastMessageTimestamp,
    required this.lastMessageSenderId,
    required this.unreadCount,
    required this.updatedAt,
  });

  factory AdminChat.fromMap(Map<String, dynamic> map) {
    return AdminChat(
      userId: map['userId'] ?? '',
      lastMessage: map['lastMessage'] ?? '',
      lastMessageType: map['lastMessageType'] ?? 'text',
      lastMessageTimestamp: (map['lastMessageTimestamp'] as Timestamp).toDate(),
      lastMessageSenderId: map['lastMessageSenderId'] ?? '',
      unreadCount: map['unreadCount'] ?? 0,
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'lastMessage': lastMessage,
      'lastMessageType': lastMessageType,
      'lastMessageTimestamp': Timestamp.fromDate(lastMessageTimestamp),
      'lastMessageSenderId': lastMessageSenderId,
      'unreadCount': unreadCount,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
