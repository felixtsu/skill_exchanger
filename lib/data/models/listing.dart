import 'package:equatable/equatable.dart';

enum ListingCategory {
  legal,
  architecture,
  accounting,
  engineering,
  coding,
  design,
  writing,
  video,
  language,
  other,
}

enum ListingFormat { online, inPerson, deliverable }

class Listing extends Equatable {
  final String id;
  final String hostId;
  final String title;
  final String description;
  final ListingCategory category;
  final ListingFormat format;
  final int priceCents;
  final String currency;
  final int deliveryDays;
  final int revisions;
  final String? coverImageUrl;
  final bool isActive;
  final DateTime createdAt;

  // Joined fields (optional, used in queries)
  final String? hostDisplayName;
  final String? hostAvatarUrl;
  final bool? hostIsVerified;
  final String? hostLicenseNo;

  const Listing({
    required this.id,
    required this.hostId,
    required this.title,
    required this.description,
    required this.category,
    required this.format,
    required this.priceCents,
    required this.currency,
    required this.deliveryDays,
    required this.revisions,
    this.coverImageUrl,
    required this.isActive,
    required this.createdAt,
    this.hostDisplayName,
    this.hostAvatarUrl,
    this.hostIsVerified,
    this.hostLicenseNo,
  });

  /// Returns true if this is a Layer A professional service
  bool get isLayerA => hostLicenseNo != null && hostLicenseNo!.isNotEmpty;

  /// Returns price in HKD formatted string
  String get priceDisplay => 'HK\$${(priceCents / 100).toStringAsFixed(0)}';

  factory Listing.fromJson(Map<String, dynamic> json) {
    return Listing(
      id: json['id'] as String,
      hostId: json['host_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      category: _parseCategory(json['category'] as String),
      format: _parseFormat(json['format'] as String),
      priceCents: json['price_cents'] as int,
      currency: json['currency'] as String? ?? 'HKD',
      deliveryDays: json['delivery_days'] as int,
      revisions: json['revisions'] as int? ?? 1,
      coverImageUrl: json['cover_image_url'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      hostDisplayName: json['host_display_name'] as String?,
      hostAvatarUrl: json['host_avatar_url'] as String?,
      hostIsVerified: json['host_is_verified'] as bool?,
      hostLicenseNo: json['host_license_no'] as String?,
    );
  }

  static ListingCategory _parseCategory(String value) {
    return ListingCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ListingCategory.other,
    );
  }

  static ListingFormat _parseFormat(String value) {
    switch (value) {
      case 'online':
        return ListingFormat.online;
      case 'in_person':
        return ListingFormat.inPerson;
      case 'deliverable':
        return ListingFormat.deliverable;
      default:
        return ListingFormat.online;
    }
  }

  String get formatString {
    switch (format) {
      case ListingFormat.online:
        return 'online';
      case ListingFormat.inPerson:
        return 'in_person';
      case ListingFormat.deliverable:
        return 'deliverable';
    }
  }

  String get categoryString => category.name;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'host_id': hostId,
      'title': title,
      'description': description,
      'category': category.name,
      'format': formatString,
      'price_cents': priceCents,
      'currency': currency,
      'delivery_days': deliveryDays,
      'revisions': revisions,
      'cover_image_url': coverImageUrl,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Listing copyWith({
    String? id,
    String? hostId,
    String? title,
    String? description,
    ListingCategory? category,
    ListingFormat? format,
    int? priceCents,
    String? currency,
    int? deliveryDays,
    int? revisions,
    String? coverImageUrl,
    bool? isActive,
    DateTime? createdAt,
    String? hostDisplayName,
    String? hostAvatarUrl,
    bool? hostIsVerified,
    String? hostLicenseNo,
  }) {
    return Listing(
      id: id ?? this.id,
      hostId: hostId ?? this.hostId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      format: format ?? this.format,
      priceCents: priceCents ?? this.priceCents,
      currency: currency ?? this.currency,
      deliveryDays: deliveryDays ?? this.deliveryDays,
      revisions: revisions ?? this.revisions,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      hostDisplayName: hostDisplayName ?? this.hostDisplayName,
      hostAvatarUrl: hostAvatarUrl ?? this.hostAvatarUrl,
      hostIsVerified: hostIsVerified ?? this.hostIsVerified,
      hostLicenseNo: hostLicenseNo ?? this.hostLicenseNo,
    );
  }

  @override
  List<Object?> get props => [
    id,
    hostId,
    title,
    description,
    category,
    format,
    priceCents,
    currency,
    deliveryDays,
    revisions,
    coverImageUrl,
    isActive,
    createdAt,
  ];
}
