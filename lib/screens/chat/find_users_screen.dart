import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart' as model;
import '../../models/chat_request_model.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';

class FindUsersScreen extends StatefulWidget {
  const FindUsersScreen({Key? key}) : super(key: key);

  @override
  _FindUsersScreenState createState() => _FindUsersScreenState();
}

class _FindUsersScreenState extends State<FindUsersScreen> {
  final _searchController = TextEditingController();
  final _authService = AuthService();
  final _chatService = ChatService();
  final _firestore = FirebaseFirestore.instance;
  String? _currentUserId;
  List<model.User> _users = [];
  bool _isLoading = false;
  Map<String, ChatRequest> _sentRequests = {};
  Map<String, bool> _activeChats = {};
  List<model.User> _allUsers = [];

  @override
  void initState() {
    super.initState();
    _currentUserId = _authService.currentUser?.uid;
    _loadUsers();
    if (_currentUserId != null) {
      _listenToSentRequests();
    }
  }

  void _listenToSentRequests() {
    _chatService.getSentChatRequests(_currentUserId!).listen((requests) {
      if (mounted) {
        setState(() {
          _sentRequests = {
            for (var request in requests) request.receiverId: request,
          };
        });
      }
    });
  }

  Future<void> _checkActiveChat(String userId) async {
    if (_currentUserId == null) return;

    final hasActiveChat = await _chatService.checkActiveChat(
      _currentUserId!,
      userId,
    );
    if (mounted) {
      setState(() {
        _activeChats[userId] = hasActiveChat;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    if (_currentUserId == null) {
      print('No current user ID found');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final snapshot = await _firestore.collection('users').get();

      final users =
          snapshot.docs.where((doc) => doc.id != _currentUserId).map((doc) {
            final data = doc.data();
            return model.User.fromMap({...data, 'id': doc.id});
          }).toList();

      for (var user in users) {
        await _checkActiveChat(user.id);
      }

      setState(() {
        _users = users;
        _allUsers = users;
      });
    } catch (e, stackTrace) {
      print('Error loading users: $e');
      print('Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading users: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _filterUsers(String query) {
    setState(() {
      final keywords =
          query
              .toLowerCase()
              .split(' ')
              .where((word) => word.isNotEmpty)
              .toList();

      if (keywords.isEmpty) {
        _users = _allUsers; // Use cached list
      } else {
        _users =
            _allUsers.where((user) {
              final name = user.name?.toLowerCase() ?? '';
              final email = user.email.toLowerCase();
              final address = user.address?.toLowerCase() ?? '';

              return keywords.any(
                (word) =>
                    name.contains(word) ||
                    email.contains(word) ||
                    address.contains(word),
              );
            }).toList();
      }
    });
  }

  Future<void> _sendChatRequest(model.User user) async {
    try {
      // Get current user data
      final currentUser = await _authService.getUserData(_currentUserId!);
      if (currentUser == null) return;

      // Send chat request
      await _chatService.sendChatRequest(
        _currentUserId!,
        user.id,
        currentUser.name ?? '',
        currentUser.profileImage ?? '',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chat request sent successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _cancelRequest(String requestId) async {
    try {
      await _chatService.cancelChatRequest(requestId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request cancelled successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Widget _buildActionButton(model.User user) {
    // If there's an active chat
    if (_activeChats[user.id] == true) {
      return TextButton(
        onPressed: null,
        child: const Text('Active Chat'),
        style: TextButton.styleFrom(foregroundColor: Colors.green),
      );
    }

    // If there's a pending request
    final request = _sentRequests[user.id];
    if (request != null) {
      if (request.status == 'pending') {
        return TextButton.icon(
          onPressed: () => _cancelRequest(request.id),
          icon: const Icon(Icons.cancel, size: 16),
          label: const Text('Cancel Request'),
          style: TextButton.styleFrom(foregroundColor: Colors.orange),
        );
      } else if (request.status == 'accepted') {
        return TextButton(
          onPressed: null,
          child: const Text('Request Accepted'),
          style: TextButton.styleFrom(foregroundColor: Colors.green),
        );
      }
    }

    // Default: Send Request button
    return TextButton(
      onPressed: () => _sendChatRequest(user),
      child: const Text('Send Request'),
    );
  }

  RichText highlightText(String source, List<String> keywords) {
    final matches = <TextSpan>[];
    final lowerSource = source.toLowerCase();

    int start = 0;

    while (start < source.length) {
      int matchIndex = -1;
      String matchedKeyword = '';

      for (var keyword in keywords) {
        if (keyword.isEmpty) continue;
        final index = lowerSource.indexOf(keyword.toLowerCase(), start);
        if (index != -1 && (matchIndex == -1 || index < matchIndex)) {
          matchIndex = index;
          matchedKeyword = source.substring(index, index + keyword.length);
        }
      }

      if (matchIndex == -1) {
        matches.add(TextSpan(text: source.substring(start)));
        break;
      }

      if (matchIndex > start) {
        matches.add(TextSpan(text: source.substring(start, matchIndex)));
      }

      matches.add(
        TextSpan(
          text: matchedKeyword,
          style: const TextStyle(backgroundColor: Colors.yellow),
        ),
      );

      start = matchIndex + matchedKeyword.length;
    }

    return RichText(
      text: TextSpan(
        style: const TextStyle(color: Colors.black),
        children: matches,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find Users', style: TextStyle(color: Colors.white)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search by Name or Address....',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: _filterUsers,
            ),
          ),
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _users.isEmpty
                    ? const Center(child: Text('No users found'))
                    : ListView.builder(
                      itemCount: _users.length,
                      itemBuilder: (context, index) {
                        final user = _users[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage:
                                user.profileImage?.isNotEmpty == true
                                    ? NetworkImage(user.profileImage!)
                                    : null,
                            child:
                                user.profileImage?.isEmpty == true
                                    ? Text(
                                      (user.name?.isNotEmpty == true)
                                          ? user.name!
                                              .substring(0, 1)
                                              .toUpperCase()
                                          : 'U',
                                    )
                                    : null,
                          ),
                          title: highlightText(
                            user.name ?? 'Unknown',
                            _searchController.text.toLowerCase().split(' '),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              highlightText(
                                user.email,
                                _searchController.text.toLowerCase().split(' '),
                              ),
                              highlightText(
                                user.address ?? '',
                                _searchController.text.toLowerCase().split(' '),
                              ),
                            ],
                          ),
                          trailing: _buildActionButton(user),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}
