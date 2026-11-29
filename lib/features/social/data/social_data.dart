import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/utils/json_utils.dart';

class SocialUser {
  const SocialUser({
    required this.id,
    required this.name,
    required this.displayName,
    required this.nickname,
    this.username = '',
    required this.totalXp,
    required this.levelNo,
  });

  final int id;
  final String name;
  final String displayName;
  final String? nickname;
  /// Unique handle used to address this traveller without ambiguity.
  final String username;
  final int totalXp;
  final int levelNo;

  factory SocialUser.fromJson(Map<String, dynamic> json) => SocialUser(
    id: asInt(json['id']),
    name: asString(json['name'], 'Traveller'),
    displayName: asString(
      json['displayName'],
      asString(json['name'], 'Traveller'),
    ),
    nickname: asStringOrNull(json['nickname']),
    username: asString(json['username']),
    totalXp: asInt(json['totalXp']),
    levelNo: asInt(json['levelNo'], 1),
  );

  /// The unambiguous label shown before a friend request is sent.
  String get handleLabel => username.isEmpty ? displayName : '@$username';
}

class FriendRequestView {
  const FriendRequestView({
    required this.id,
    required this.direction,
    required this.user,
    required this.createdAt,
    required this.status,
  });

  final int id;
  final String direction;
  final SocialUser user;
  final DateTime? createdAt;
  final String status;

  factory FriendRequestView.fromJson(Map<String, dynamic> json) =>
      FriendRequestView(
        id: asInt(json['id']),
        direction: asString(json['direction'], 'incoming'),
        user: SocialUser.fromJson(asMap(json['user'])),
        createdAt: asDate(json['createdAt']),
        status: asString(json['status'], 'pending'),
      );
}

class AddFriendResult {
  const AddFriendResult({required this.accepted, this.friend});

  final bool accepted;
  final SocialUser? friend;
}

class FriendsData {
  const FriendsData({required this.friends, required this.requests});

  final List<SocialUser> friends;
  final List<FriendRequestView> requests;

  factory FriendsData.fromJson(Map<String, dynamic> json) => FriendsData(
    friends: asMapList(json['friends']).map(SocialUser.fromJson).toList(),
    requests: asMapList(json['requests'])
        .map(FriendRequestView.fromJson)
        .toList(),
  );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.body,
    required this.kind,
    required this.payload,
    required this.createdAt,
  });

  final int id;
  final int conversationId;
  final int senderId;
  final String body;
  final String kind;
  final Map<String, dynamic> payload;
  final DateTime? createdAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: asInt(json['id']),
    conversationId: asInt(json['conversationId']),
    senderId: asInt(json['senderId']),
    body: asString(json['body']),
    kind: asString(json['kind'], 'text'),
    payload: asMap(json['payload']),
    createdAt: asDate(json['createdAt']),
  );
}

class ConversationView {
  const ConversationView({
    required this.id,
    required this.friend,
    required this.lastMessage,
    required this.unreadCount,
    required this.updatedAt,
  });

  final int id;
  final SocialUser friend;
  final ChatMessage? lastMessage;
  final int unreadCount;
  final DateTime? updatedAt;

  factory ConversationView.fromJson(Map<String, dynamic> json) =>
      ConversationView(
        id: asInt(json['id']),
        friend: SocialUser.fromJson(asMap(json['friend'] ?? json['otherUser'])),
        lastMessage: json['lastMessage'] == null
            ? null
            : ChatMessage.fromJson(asMap(json['lastMessage'])),
        unreadCount: asInt(json['unreadCount']),
        updatedAt: asDate(json['updatedAt']),
      );
}

class ConversationDetail {
  const ConversationDetail({required this.id, required this.friend});

  final int id;
  final SocialUser friend;

  factory ConversationDetail.fromJson(Map<String, dynamic> json) =>
      ConversationDetail(
        id: asInt(json['id']),
        friend: SocialUser.fromJson(asMap(json['friend'] ?? json['otherUser'])),
      );
}

/// The server may wrap responses in `data`; accept both shapes so the app keeps
/// working if the API envelope changes.
Map<String, dynamic> _payload(dynamic response) {
  final map = asMap(response);
  final data = map['data'];
  return data is Map ? asMap(data) : map;
}

final socialRepositoryProvider = Provider<SocialRepository>((ref) {
  return SocialRepository(ref.watch(apiClientProvider));
});

class SocialRepository {
  SocialRepository(this._api);

  final ApiClient _api;

  Future<FriendsData> friends() async =>
      FriendsData.fromJson(_payload(await _api.get('/friends')));

  /// Searches public traveller profiles by user id, username or name.
  Future<List<SocialUser>> searchUsers(String query) async {
    final response = _payload(
      await _api.get('/users/search', query: {'q': query}),
    );
    return asMapList(response['users']).map(SocialUser.fromJson).toList();
  }

  /// Sends the id chosen from a search result, never a guessed display name.
  Future<AddFriendResult> addFriend({
    int? userId,
    String? username,
    String? handle,
  }) async {
    final body = <String, dynamic>{
      'userId': ?userId,
      if (username != null && username.trim().isNotEmpty)
        'username': username.trim().toLowerCase(),
      if (handle != null && handle.trim().isNotEmpty)
        'handle': handle.trim(),
    };
    final response = _payload(
      await _api.post('/friends/requests', body: body),
    );
    final friend = response['friend'];
    return AddFriendResult(
      accepted: asBool(response['accepted']),
      friend: friend == null ? null : SocialUser.fromJson(asMap(friend)),
    );
  }

  Future<SocialUser?> acceptRequest(int requestId) async {
    final response = _payload(
      await _api.post('/friends/requests/$requestId/accept'),
    );
    final friend = response['friend'];
    return friend == null ? null : SocialUser.fromJson(asMap(friend));
  }

  Future<void> declineRequest(int requestId) async {
    await _api.post('/friends/requests/$requestId/decline');
  }

  Future<void> removeFriend(int friendId) async {
    await _api.delete('/friends/$friendId');
  }

  Future<List<ConversationView>> conversations() async {
    final response = _payload(await _api.get('/conversations'));
    return asMapList(response['conversations'])
        .map(ConversationView.fromJson)
        .toList();
  }

  Future<ConversationDetail> startConversation(int friendId) async {
    final response = _payload(
      await _api.post('/conversations', body: {'friendId': friendId}),
    );
    return ConversationDetail.fromJson(
      asMap(response['conversation'] ?? response),
    );
  }

  Future<List<ChatMessage>> messages(
    int conversationId, {
    int? before,
    int limit = 30,
  }) async {
    final query = <String, dynamic>{'limit': limit};
    if (before != null) query['before'] = before;
    final response = _payload(
      await _api.get('/conversations/$conversationId/messages', query: query),
    );
    return asMapList(response['messages']).map(ChatMessage.fromJson).toList();
  }

  Future<ChatMessage> sendMessage(
    int conversationId, {
    String? body,
    String kind = 'text',
    Map<String, dynamic>? payload,
  }) async {
    final request = <String, dynamic>{'kind': kind};
    if (body != null && body.trim().isNotEmpty) request['body'] = body.trim();
    if (payload != null) request['payload'] = payload;
    final response = _payload(
      await _api.post('/conversations/$conversationId/messages', body: request),
    );
    return ChatMessage.fromJson(asMap(response['message']));
  }

  Future<void> markRead(int conversationId) async {
    await _api.post('/conversations/$conversationId/read');
  }
}

final friendsProvider = FutureProvider.autoDispose<FriendsData>((ref) {
  return ref.watch(socialRepositoryProvider).friends();
});

final conversationsProvider =
    FutureProvider.autoDispose<List<ConversationView>>((ref) {
      return ref.watch(socialRepositoryProvider).conversations();
    });

final conversationMessagesProvider = FutureProvider.autoDispose
    .family<List<ChatMessage>, int>((ref, conversationId) {
      return ref.watch(socialRepositoryProvider).messages(conversationId);
    });
