import '../../core/utils/date_utils.dart';

class UserModel {
  final String uid;
  final String? name;
  final String? email;
  final String? photoURL;
  final String provider;
  final DateTime createdAt;
  final List<String>? interests;
  final bool notificationsEnabled;

  UserModel({
    required this.uid,
    this.name,
    this.email,
    this.photoURL,
    required this.provider,
    required this.createdAt,
    this.interests,
    this.notificationsEnabled = true,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'] as String? ?? '',
      name: json['name'] as String?,
      email: json['email'] as String?,
      photoURL: json['photoURL'] as String?,
      provider: json['provider'] as String? ?? 'email',
      createdAt: parseTimestamp(json['createdAt']),
      interests: json['interests'] != null
          ? List<String>.from(json['interests'] as List)
          : null,
      notificationsEnabled:
          json['notificationsEnabled'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'photoURL': photoURL,
      'provider': provider,
      'createdAt': createdAt,
      'interests': interests,
      'notificationsEnabled': notificationsEnabled,
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? photoURL,
    String? provider,
    DateTime? createdAt,
    List<String>? interests,
    bool? notificationsEnabled,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      photoURL: photoURL ?? this.photoURL,
      provider: provider ?? this.provider,
      createdAt: createdAt ?? this.createdAt,
      interests: interests ?? this.interests,
      notificationsEnabled:
          notificationsEnabled ?? this.notificationsEnabled,
    );
  }
}
