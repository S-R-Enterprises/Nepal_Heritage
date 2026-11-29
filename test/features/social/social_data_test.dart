import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_heritage/features/bookings/data/bookings_data.dart';
import 'package:nepal_heritage/features/social/data/social_data.dart';

void main() {
  test('friends payload parses users and requests', () {
    final data = FriendsData.fromJson({
      'friends': [
        {
          'id': 12,
          'name': 'Sita Sharma',
          'displayName': 'Sita',
          'nickname': 'sita',
          'username': 'sita_sharma',
          'totalXp': 1200,
          'levelNo': 3,
        },
      ],
      'requests': [
        {
          'id': 7,
          'direction': 'incoming',
          'status': 'pending',
          'createdAt': '2026-11-25T10:00:00.000Z',
          'user': {
            'id': 13,
            'name': 'Hari Thapa',
            'displayName': 'Hari',
            'username': 'hari_thapa',
            'totalXp': 50,
            'levelNo': 1,
          },
        },
      ],
    });

    expect(data.friends, hasLength(1));
    expect(data.friends.first.displayName, 'Sita');
    expect(data.friends.first.username, 'sita_sharma');
    // The preview shows the unique handle, not just a duplicateable name.
    expect(data.friends.first.handleLabel, '@sita_sharma');
    expect(data.friends.first.levelNo, 3);
    expect(data.requests.first.direction, 'incoming');
    expect(data.requests.first.user.id, 13);
    expect(data.requests.first.user.handleLabel, '@hari_thapa');
    expect(data.requests.first.createdAt, isNotNull);
  });

  test('messages parse share payloads for deep links', () {
    final message = ChatMessage.fromJson({
      'id': 99,
      'conversationId': 4,
      'senderId': 13,
      'body': 'Patan Durbar Square',
      'kind': 'share',
      'payload': {'type': 'site', 'id': 22, 'title': 'Patan Durbar Square'},
      'createdAt': '2026-11-25T10:05:00.000Z',
    });

    expect(message.kind, 'share');
    expect(message.payload['type'], 'site');
    expect(message.payload['id'], 22);
  });

  test('payment config defaults to eSewa test mode', () {
    final config = PaymentConfig.fromJson({});

    expect(config.isEsewaTest, isTrue);
    expect(config.defaultFlow, 'intent');
  });
}
