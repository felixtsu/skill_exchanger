import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/review.dart';

class ReviewRepository {
  final SupabaseClient _client;

  ReviewRepository(this._client);

  /// Create a review for an order.
  Future<Review> createReview({
    required String orderId,
    required String reviewerId,
    required String revieweeId,
    required int rating,
    required String comment,
  }) async {
    final data = {
      'order_id': orderId,
      'reviewer_id': reviewerId,
      'reviewee_id': revieweeId,
      'rating': rating,
      'comment': comment,
    };

    final res = await _client.from('reviews').insert(data).select().single();
    return _reviewFromJson(res);
  }

  /// Get reviews for a specific reviewee (host).
  Future<List<Review>> getReviewsForHost(String hostId) async {
    final res = await _client
        .from('reviews')
        .select('''
          *,
          profiles_reviewer:reviewer_id (display_name),
          orders:order_id (listing_id)
        ''')
        .eq('reviewee_id', hostId)
        .order('created_at', ascending: false);
    return res.map((e) => _reviewFromJson(e)).toList();
  }

  /// Get reviews attached to one order.
  Future<List<Review>> getReviewsForOrder(String orderId) async {
    final res = await _client
        .from('reviews')
        .select('''
          *,
          profiles_reviewer:reviewer_id (display_name),
          profiles_reviewee:reviewee_id (display_name)
        ''')
        .eq('order_id', orderId)
        .order('created_at', ascending: false);
    return res.map((e) => _reviewFromJson(e)).toList();
  }

  /// Get reviews for a specific listing (via orders).
  Future<List<Review>> getReviewsForListing(String listingId) async {
    // Get order IDs for this listing
    final orders = await _client
        .from('orders')
        .select('id')
        .eq('listing_id', listingId);

    final orderIds = orders.map((e) => e['id'] as String).toList();
    if (orderIds.isEmpty) return [];

    // Fetch all reviews and filter client-side (no in_ support in this postgrest version)
    final res = await _client
        .from('reviews')
        .select('''
          *,
          profiles_reviewer:reviewer_id (display_name)
        ''')
        .order('created_at', ascending: false);
    final allReviews = res.map((e) => _reviewFromJson(e)).toList();
    return allReviews.where((r) => orderIds.contains(r.orderId)).toList();
  }

  /// Check if user has already reviewed an order.
  Future<bool> hasReviewed(String orderId, String reviewerId) async {
    final res = await _client
        .from('reviews')
        .select('id')
        .eq('order_id', orderId)
        .eq('reviewer_id', reviewerId)
        .maybeSingle();
    return res != null;
  }

  /// Get all reviews by a reviewer.
  Future<List<Review>> getReviewsByUser(String reviewerId) async {
    final res = await _client
        .from('reviews')
        .select('''
          *,
          profiles_reviewee:reviewee_id (display_name),
          orders:order_id (listing_id)
        ''')
        .eq('reviewer_id', reviewerId)
        .order('created_at', ascending: false);
    return res.map((e) => _reviewFromJson(e)).toList();
  }

  Review _reviewFromJson(Map<String, dynamic> json) {
    final reviewer = json['profiles_reviewer'] as Map<String, dynamic>?;
    final reviewee = json['profiles_reviewee'] as Map<String, dynamic>?;
    final order = json['orders'] as Map<String, dynamic>?;

    return Review(
      id: json['id'] as String,
      orderId: json['order_id'] as String,
      reviewerId: json['reviewer_id'] as String,
      revieweeId: json['reviewee_id'] as String,
      rating: json['rating'] as int,
      comment: json['comment'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      reviewerDisplayName: reviewer?['display_name'] as String?,
      revieweeDisplayName: reviewee?['display_name'] as String?,
      listingTitle: order?['id'] is String
          ? '訂單 ${(order!['id'] as String).substring(0, 8)}'
          : null,
    );
  }
}
