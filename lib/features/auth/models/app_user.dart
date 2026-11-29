import '../../../core/utils/json_utils.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.countryCode,
    required this.role,
    required this.nickname,
    this.username = '',
    required this.leaderboardOptIn,
    required this.language,
    required this.totalXp,
    required this.levelNo,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String email;
  final String? phone;
  final String countryCode;
  final String role;
  final String? nickname;
  /// Unique, case-insensitive handle used to find this traveller.
  final String username;
  final bool leaderboardOptIn;
  final String language;
  final int totalXp;
  final int levelNo;
  final DateTime? createdAt;

  String get displayName =>
      (nickname == null || nickname!.isEmpty) ? name : nickname!;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: asInt(json['id']),
      name: asString(json['name'], 'Traveller'),
      email: asString(json['email']),
      phone: asStringOrNull(json['phone']),
      countryCode: asString(json['countryCode'], 'NP'),
      role: asString(json['role'], 'traveler'),
      nickname: asStringOrNull(json['nickname']),
      username: asString(json['username']),
      leaderboardOptIn: asBool(json['leaderboardOptIn']),
      language: asString(json['language'], 'en'),
      totalXp: asInt(json['totalXp']),
      levelNo: asInt(json['levelNo'], 1),
      createdAt: asDate(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'countryCode': countryCode,
    'role': role,
    'nickname': nickname,
    'username': username,
    'leaderboardOptIn': leaderboardOptIn,
    'language': language,
    'totalXp': totalXp,
    'levelNo': levelNo,
    'createdAt': createdAt?.toIso8601String(),
  };
}
