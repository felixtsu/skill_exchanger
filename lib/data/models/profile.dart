import 'package:equatable/equatable.dart';

class Profile extends Equatable {
  final String id;
  final String displayName;
  final String? bio;
  final String? avatarUrl;
  final bool isHost;
  final String? licenseNo;
  final String? licenseAuthority;
  final bool isVerified;
  final DateTime createdAt;

  const Profile({
    required this.id,
    required this.displayName,
    this.bio,
    this.avatarUrl,
    required this.isHost,
    this.licenseNo,
    this.licenseAuthority,
    required this.isVerified,
    required this.createdAt,
  });

  /// Returns true if this is a Layer A professional service
  bool get isLayerA => licenseNo != null && licenseNo!.isNotEmpty;

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      displayName: json['display_name'] as String,
      bio: json['bio'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      isHost: json['is_host'] as bool? ?? true,
      licenseNo: json['license_no'] as String?,
      licenseAuthority: json['license_authority'] as String?,
      isVerified: json['is_verified'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'display_name': displayName,
      'bio': bio,
      'avatar_url': avatarUrl,
      'is_host': isHost,
      'license_no': licenseNo,
      'license_authority': licenseAuthority,
      'is_verified': isVerified,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Profile copyWith({
    String? id,
    String? displayName,
    String? bio,
    String? avatarUrl,
    bool? isHost,
    String? licenseNo,
    String? licenseAuthority,
    bool? isVerified,
    DateTime? createdAt,
  }) {
    return Profile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isHost: isHost ?? this.isHost,
      licenseNo: licenseNo ?? this.licenseNo,
      licenseAuthority: licenseAuthority ?? this.licenseAuthority,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    displayName,
    bio,
    avatarUrl,
    isHost,
    licenseNo,
    licenseAuthority,
    isVerified,
    createdAt,
  ];
}
