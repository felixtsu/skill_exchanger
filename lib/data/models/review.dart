import 'package:equatable/equatable.dart';

class Review extends Equatable {
  final String id;
  final String orderId;
  final String reviewerId;
  final String revieweeId;
  final int rating;
  final String comment;
  final DateTime createdAt;

  // Joined fields
  final String? reviewerDisplayName;
  final String? revieweeDisplayName;
  final String? listingTitle;

  const Review({
    required this.id,
    required this.orderId,
    required this.reviewerId,
    required this.revieweeId,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.reviewerDisplayName,
    this.revieweeDisplayName,
    this.listingTitle,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id'] as String,
      orderId: json['order_id'] as String,
      reviewerId: json['reviewer_id'] as String,
      revieweeId: json['reviewee_id'] as String,
      rating: json['rating'] as int,
      comment: json['comment'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      reviewerDisplayName: json['reviewer_display_name'] as String?,
      revieweeDisplayName: json['reviewee_display_name'] as String?,
      listingTitle: json['listing_title'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_id': orderId,
      'reviewer_id': reviewerId,
      'reviewee_id': revieweeId,
      'rating': rating,
      'comment': comment,
      'created_at': createdAt.toIso8601String(),
    };
  }

  @override
  List<Object?> get props => [
    id,
    orderId,
    reviewerId,
    revieweeId,
    rating,
    comment,
    createdAt,
  ];
}
