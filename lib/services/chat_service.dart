import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:women_safety/models/admin_chat.dart';
import '../models/chat_message_model.dart';
import '../models/chat_request_model.dart';
import '../models/user_model.dart' as model;

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  // Helper method to create chat ID
  String _createChatId(String userId1, String userId2) {
    // Sort IDs to ensure consistent chat ID regardless of who initiates
    final sortedIds = [userId1, userId2]..sort();
    return '${sortedIds[0]}_${sortedIds[1]}';
  }

  // Send chat request
  Future<void> sendChatRequest(
    String senderId,
    String receiverId,
    String senderName,
    String senderImage,
  ) async {
    try {
      print(
        'Sending chat request: sender=$senderId, receiver=$receiverId',
      ); // Debug log

      // Check if a chat already exists
      final chatId = _createChatId(senderId, receiverId);
      final existingChat =
          await _firestore.collection('chats').doc(chatId).get();

      if (existingChat.exists) {
        print('Chat already exists between these users');
        throw Exception('A chat already exists between these users');
      }

      // Check if there's a pending request
      final existingRequest =
          await _firestore
              .collection('chat_requests')
              .where('senderId', isEqualTo: senderId)
              .where('receiverId', isEqualTo: receiverId)
              .where('status', isEqualTo: 'pending')
              .get();

      if (existingRequest.docs.isNotEmpty) {
        print('Pending request already exists');
        throw Exception('A pending request already exists');
      }

      final request = ChatRequest(
        id: _uuid.v4(),
        senderId: senderId,
        receiverId: receiverId,
        senderName: senderName,
        senderImage: senderImage,
        status: 'pending',
        timestamp: DateTime.now(),
      );

      await _firestore
          .collection('chat_requests')
          .doc(request.id)
          .set(request.toMap());

      print('Chat request sent successfully: ${request.id}'); // Debug log
    } catch (e) {
      print('Error sending chat request: $e');
      throw e;
    }
  }

  // Get chat requests for a user
  Stream<List<ChatRequest>> getChatRequests(String userId) {
    try {
      print('Fetching chat requests for user: $userId'); // Debug log

      return _firestore
          .collection('chat_requests')
          .where('receiverId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .snapshots()
          .map((snapshot) {
            final requests =
                snapshot.docs
                    .map((doc) => ChatRequest.fromMap(doc.data()))
                    .toList();

            // Sort manually since we can't rely on the index yet
            requests.sort((a, b) => b.timestamp.compareTo(a.timestamp));

            print('Found ${requests.length} chat requests'); // Debug log
            if (requests.isNotEmpty) {
              print('First request timestamp: ${requests.first.timestamp}');
            }

            return requests;
          });
    } catch (e) {
      print('Error setting up chat requests stream: $e');
      return Stream.value([]);
    }
  }

  // Accept chat request
  Future<void> acceptChatRequest(String requestId, String currentUserId) async {
    try {
      final requestDoc =
          await _firestore.collection('chat_requests').doc(requestId).get();

      if (!requestDoc.exists) {
        print('Chat request not found: $requestId');
        return;
      }

      final request = ChatRequest.fromMap(requestDoc.data()!);

      // Update request status
      await requestDoc.reference.update({'status': 'accepted'});

      // Create or update chat document
      final chatId = _createChatId(request.senderId, request.receiverId);
      await _firestore.collection('chats').doc(chatId).set({
        'participants': [request.senderId, request.receiverId],
        'lastMessage': null,
        'lastMessageType': null,
        'lastMessageTime': null,
        'lastMessageSenderId': null,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      print('Chat request accepted successfully');
    } catch (e) {
      print('Error accepting chat request: $e');
      throw e;
    }
  }

  // Reject chat request
  Future<void> rejectChatRequest(String requestId) async {
    final requestDoc =
        await _firestore
            .collectionGroup('chat_requests_received')
            .where('id', isEqualTo: requestId)
            .get();

    if (requestDoc.docs.isNotEmpty) {
      final request = ChatRequest.fromMap(requestDoc.docs.first.data());

      // Update status in sender's collection
      await _firestore
          .collection('users')
          .doc(request.senderId)
          .collection('chat_requests_sent')
          .doc(requestId)
          .update({'status': 'rejected'});

      // Update status in receiver's collection
      await _firestore
          .collection('users')
          .doc(request.receiverId)
          .collection('chat_requests_received')
          .doc(requestId)
          .update({'status': 'rejected'});
    }
  }

  // Get chat list (accepted chats)
  Stream<List<model.User>> getChatList(String userId) {
    try {
      return _firestore
          .collection('chats')
          .where('participants', arrayContains: userId)
          .snapshots()
          .asyncMap((snapshot) async {
            final List<model.User> chatUsers = [];
            for (var doc in snapshot.docs) {
              final participants = List<String>.from(
                doc.data()['participants'],
              );
              final otherUserId = participants.firstWhere((id) => id != userId);

              final userDoc =
                  await _firestore.collection('users').doc(otherUserId).get();

              if (userDoc.exists) {
                chatUsers.add(model.User.fromMap(userDoc.data()!));
              }
            }
            return chatUsers;
          });
    } catch (e) {
      print('Error getting chat list: $e');
      return Stream.value([]);
    }
  }

  // Send message
  Future<void> sendMessage(
    String senderId,
    String receiverId,
    String message, {
    String messageType = 'text',
  }) async {
    try {
      final chatId = _createChatId(senderId, receiverId);
      final messageId = _uuid.v4();
      final timestamp = DateTime.now();

      final chatMessage = ChatMessage(
        id: messageId,
        senderId: senderId,
        receiverId: receiverId,
        message: message,
        messageType: messageType,
        timestamp: timestamp,
        isRead: false,
      );

      // Create batch for atomic operations
      final batch = _firestore.batch();

      // Add message to messages subcollection
      final messageRef = _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId);
      batch.set(messageRef, chatMessage.toMap());

      // Update chat document with last message info
      final chatRef = _firestore.collection('chats').doc(chatId);
      batch.update(chatRef, {
        'lastMessage': message,
        'lastMessageType': messageType,
        'lastMessageTime': timestamp,
        'lastMessageSenderId': senderId,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
      print('Message sent successfully');
    } catch (e) {
      print('Error sending message: $e');
      throw e;
    }
  }

  // Get messages between two users
  Stream<List<ChatMessage>> getMessages(String userId1, String userId2) {
    try {
      final chatId = _createChatId(userId1, userId2);
      return _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .snapshots()
          .map((snapshot) {
            final messages =
                snapshot.docs
                    .map((doc) => ChatMessage.fromMap(doc.data()))
                    .toList();

            // Mark messages as read
            _markMessagesAsRead(chatId, userId1, messages);

            return messages;
          });
    } catch (e) {
      print('Error getting messages: $e');
      return Stream.value([]);
    }
  }

  // Helper method to mark messages as read
  Future<void> _markMessagesAsRead(
    String chatId,
    String currentUserId,
    List<ChatMessage> messages,
  ) async {
    try {
      final batch = _firestore.batch();
      var hasUnreadMessages = false;

      for (var message in messages) {
        if (message.receiverId == currentUserId && !message.isRead) {
          hasUnreadMessages = true;
          final messageRef = _firestore
              .collection('chats')
              .doc(chatId)
              .collection('messages')
              .doc(message.id);
          batch.update(messageRef, {'isRead': true});
        }
      }

      if (hasUnreadMessages) {
        await batch.commit();
      }
    } catch (e) {
      print('Error marking messages as read: $e');
    }
  }

  // Get unread message count
  Stream<int> getUnreadMessageCount(String userId) {
    try {
      return _firestore
          .collection('chats')
          .where('participants', arrayContains: userId)
          .snapshots()
          .asyncMap((chatSnapshot) async {
            int totalUnread = 0;
            for (var chatDoc in chatSnapshot.docs) {
              final unreadMessages =
                  await _firestore
                      .collection('chats')
                      .doc(chatDoc.id)
                      .collection('messages')
                      .where('receiverId', isEqualTo: userId)
                      .where('isRead', isEqualTo: false)
                      .count()
                      .get();
              totalUnread += (unreadMessages.count ?? 0);
            }
            return totalUnread;
          });
    } catch (e) {
      print('Error getting unread message count: $e');
      return Stream.value(0);
    }
  }

  // Check if chat request exists
  Future<bool> checkChatRequestExists(
    String senderId,
    String receiverId,
  ) async {
    try {
      final snapshot =
          await _firestore
              .collection('chat_requests')
              .where('senderId', isEqualTo: senderId)
              .where('receiverId', isEqualTo: receiverId)
              .get();
      return snapshot.docs.isNotEmpty;
    } catch (e) {
      print('Error checking chat request: $e');
      return false;
    }
  }

  // Get last message for a chat
  Stream<ChatMessage?> getLastMessage(String userId1, String userId2) {
    try {
      final chatId = _createChatId(userId1, userId2);
      return _firestore
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .limit(1)
          .snapshots()
          .map((snapshot) {
            if (snapshot.docs.isEmpty) return null;
            return ChatMessage.fromMap(snapshot.docs.first.data());
          });
    } catch (e) {
      print('Error getting last message: $e');
      return Stream.value(null);
    }
  }

  // Get sent chat requests for a user
  Stream<List<ChatRequest>> getSentChatRequests(String userId) {
    try {
      print('Fetching sent chat requests for user: $userId'); // Debug log

      return _firestore
          .collection('chat_requests')
          .where('senderId', isEqualTo: userId)
          .snapshots()
          .map((snapshot) {
            final requests =
                snapshot.docs
                    .map((doc) => ChatRequest.fromMap(doc.data()))
                    .toList();

            requests.sort((a, b) => b.timestamp.compareTo(a.timestamp));
            return requests;
          });
    } catch (e) {
      print('Error getting sent chat requests: $e');
      return Stream.value([]);
    }
  }

  // Cancel chat request
  Future<void> cancelChatRequest(String requestId) async {
    try {
      await _firestore.collection('chat_requests').doc(requestId).delete();
      print('Chat request cancelled successfully');
    } catch (e) {
      print('Error cancelling chat request: $e');
      throw e;
    }
  }

  // Check if users have an active chat
  Future<bool> checkActiveChat(String userId1, String userId2) async {
    try {
      final chatId = _createChatId(userId1, userId2);
      final chatDoc = await _firestore.collection('chats').doc(chatId).get();
      return chatDoc.exists;
    } catch (e) {
      print('Error checking active chat: $e');
      return false;
    }
  }

  // Admin messaging methods
  Future<void> sendAdminMessage(
    String userId,
    String message, {
    String messageType = 'text',
  }) async {
    try {
      // Reference to the admin chat document and messages subcollection
      final adminChatDocRef = _firestore.collection('admin_chats').doc(userId);
      final adminChatMessagesRef = adminChatDocRef.collection('messages');

      final timestamp = DateTime.now();

      // Create the chat message
      final chatMessage = ChatMessage(
        id: '',
        senderId: userId,
        receiverId: 'admin',
        message: message,
        messageType: messageType,
        timestamp: timestamp,
        isRead: false,
      );

      // Add the message to the messages subcollection
      final doc = await adminChatMessagesRef.add(chatMessage.toMap());
      await adminChatMessagesRef.doc(doc.id).update({'id': doc.id});

      // Update the admin_chats document with the last message info
      await adminChatDocRef.set({
        'lastMessage': message,
        'lastMessageType': messageType,
        'lastMessageTimestamp': timestamp,
        'lastMessageSenderId': userId,
        'unreadCount': FieldValue.increment(1),
        'userId': userId,
        'updatedAt': timestamp,
      }, SetOptions(merge: true));
    } catch (e) {
      print('Error sending admin message: $e');
      rethrow;
    }
  }

  Stream<List<ChatMessage>> getAdminMessages(String userId) {
    return _firestore
        .collection('admin_chats')
        .doc(userId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => ChatMessage.fromMap(doc.data()))
                  .toList(),
        );
  }

  // Mark admin messages as read
  Future<void> markAdminMessagesAsRead(String userId) async {
    try {
      final adminChatDocRef = _firestore.collection('admin_chats').doc(userId);
      final adminChatMessagesRef = adminChatDocRef.collection('messages');

      // Get unread messages where receiver is the current user
      final unreadMessages =
          await adminChatMessagesRef
              .where('isRead', isEqualTo: false)
              .where('receiverId', isEqualTo: userId)
              .get();

      // Update each message
      final batch = _firestore.batch();
      for (var doc in unreadMessages.docs) {
        batch.update(doc.reference, {'isRead': true});
      }
      await batch.commit();

      // Reset unread count in admin_chats document
      await adminChatDocRef.update({'unreadCount': 0});
    } catch (e) {
      print('Error marking messages as read: $e');
      rethrow;
    }
  }

  // Get unread admin message count
  Stream<int> getUnreadAdminMessageCount(String userId) {
    return _firestore
        .collection('admin_chats')
        .doc(userId)
        .collection('messages')
        .where('receiverId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> sendMessageAsAdmin(
    String userId,
    String message, {
    String messageType = 'text',
  }) async {
    try {
      // Reference to the admin chat document and messages subcollection
      final adminChatDocRef = _firestore.collection('admin_chats').doc(userId);
      final adminChatMessagesRef = adminChatDocRef.collection('messages');

      final timestamp = DateTime.now();

      // Create the chat message
      final chatMessage = ChatMessage(
        id: '',
        senderId: 'admin',
        receiverId: userId,
        message: message,
        messageType: messageType,
        timestamp: timestamp,
        isRead: false,
      );

      // Add the message to the messages subcollection
      final doc = await adminChatMessagesRef.add(chatMessage.toMap());
      await adminChatMessagesRef.doc(doc.id).update({'id': doc.id});

      // Update the admin_chats document with the last message info
      await adminChatDocRef.set({
        'lastMessage': message,
        'lastMessageType': messageType,
        'lastMessageTimestamp': timestamp,
        'lastMessageSenderId': 'admin',
        'userId': userId,
        'updatedAt': timestamp,
      }, SetOptions(merge: true));

      // Send notification to the user
      await _sendChatNotification(
        userId: userId,
        message: message,
        title: 'New message from Admin',
      );
    } catch (e) {
      print('Error sending admin message: $e');
      rethrow;
    }
  }

  Future<void> _sendChatNotification({
    required String userId,
    required String message,
    required String title,
  }) async {
    try {
      // Get user's FCM token from Firestore
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final fcmToken = userDoc.data()?['fcmToken'];

      if (fcmToken != null) {
        // Send FCM notification
        await _firestore.collection('notifications').add({
          'token': fcmToken,
          'title': title,
          'body': message,
          'type': 'chat',
          'userId': userId,
          'timestamp': DateTime.now(),
          'isRead': false,
        });
      }
    } catch (e) {
      print('Error sending chat notification: $e');
    }
  }

  // Stream of admin chat messages
  Stream<List<ChatMessage>> adminChatMessagesStream(String userId) {
    return _firestore
        .collection('admin_chats')
        .doc(userId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => ChatMessage.fromMap(doc.data()))
                  .toList(),
        );
  }

  // Stream of admin chats list
  Stream<List<AdminChat>> adminChatsStream() {
    return _firestore
        .collection('admin_chats')
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs
                  .map((doc) => AdminChat.fromMap(doc.data()))
                  .toList(),
        );
  }
}
