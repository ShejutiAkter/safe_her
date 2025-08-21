import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import '../../models/chat_message_model.dart';
import '../../models/chat_request_model.dart';
import '../../models/user_model.dart' as model;
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import 'chat_detail_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({Key? key}) : super(key: key);

  @override
  _ChatListScreenState createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  final _authService = AuthService();
  final _chatService = ChatService();
  late TabController _tabController;
  String? _currentUserId;
  final Map<String, StreamSubscription> _subscriptions = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _currentUserId = _authService.currentUser?.uid;
  }

  @override
  void dispose() {
    // Cancel all stream subscriptions
    for (var subscription in _subscriptions.values) {
      subscription.cancel();
    }
    _subscriptions.clear();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (_currentUserId == null) {
      return const Center(child: Text('Please login to access chats'));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Chats',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelStyle: TextStyle(color: Colors.white),
          labelColor: Colors.white,
          tabs: const [Tab(text: 'Messages'), Tab(text: 'Requests')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildChatList(), _buildRequestList()],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'chat_list_fab',
        child: const Icon(Icons.person_add),
        onPressed: () => Navigator.pushNamed(context, '/find_users'),
      ),
    );
  }

  Widget _buildChatList() {
    return StreamBuilder<List<model.User>>(
      stream: _chatService.getChatList(_currentUserId!),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final users = snapshot.data ?? [];
        if (users.isEmpty) {
          return const Center(child: Text('No chats yet'));
        }

        return ListView.builder(
          key: const PageStorageKey('chat_list'),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index];
            return _buildChatTile(user);
          },
        );
      },
    );
  }

  Widget _buildChatTile(model.User user) {
    return StreamBuilder<ChatMessage?>(
      stream: _chatService.getLastMessage(_currentUserId!, user.id),
      builder: (context, lastMessageSnapshot) {
        final lastMessage = lastMessageSnapshot.data;

        return ListTile(
          leading: CircleAvatar(
            backgroundImage:
                user.profileImage?.isNotEmpty == true
                    ? NetworkImage(user.profileImage!)
                    : null,
            child:
                user.profileImage?.isEmpty == true
                    ? Text(user.name?.substring(0, 1).toUpperCase() ?? 'U')
                    : null,
          ),
          title: Text(user.name ?? 'Unknown'),
          subtitle:
              lastMessage != null
                  ? Text(
                    lastMessage.messageType == 'text'
                        ? lastMessage.message
                        : '📷 Image',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  )
                  : const Text('No messages yet'),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (lastMessage != null)
                Text(
                  DateFormat('HH:mm').format(lastMessage.timestamp),
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              const SizedBox(height: 4),
              StreamBuilder<int>(
                stream: _chatService.getUnreadMessageCount(_currentUserId!),
                builder: (context, unreadSnapshot) {
                  final unreadCount = unreadSnapshot.data ?? 0;
                  if (unreadCount == 0) return const SizedBox();

                  return Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Colors.purple,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      unreadCount.toString(),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  );
                },
              ),
            ],
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatDetailScreen(user: user),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRequestList() {
    if (_currentUserId == null) {
      return const Center(child: Text('Please login to view requests'));
    }

    return StreamBuilder<List<ChatRequest>>(
      stream: _chatService.getChatRequests(_currentUserId!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error loading requests: ${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final requests = snapshot.data ?? [];
        if (requests.isEmpty) {
          return const Center(child: Text('No pending requests'));
        }

        return ListView.builder(
          key: const PageStorageKey('request_list'),
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];
            return ListTile(
              leading: CircleAvatar(
                backgroundImage:
                    request.senderImage.isNotEmpty
                        ? NetworkImage(request.senderImage)
                        : null,
                child:
                    request.senderImage.isEmpty
                        ? Text(request.senderName[0].toUpperCase())
                        : null,
              ),
              title: Text(request.senderName),
              subtitle: Text(_formatTimestamp(request.timestamp)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.check, color: Colors.green),
                    onPressed: () => _handleAcceptRequest(request),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () => _handleRejectRequest(request),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'just now';
    }
  }

  Future<void> _handleAcceptRequest(ChatRequest request) async {
    try {
      await _chatService.acceptChatRequest(request.id, _currentUserId!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chat request accepted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Error accepting request: $e'); // Debug log
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error accepting request: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleRejectRequest(ChatRequest request) async {
    try {
      // Implement reject functionality
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chat request rejected'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      print('Error rejecting request: $e'); // Debug log
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error rejecting request: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
