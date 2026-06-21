import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/listing.dart';

class ListingRepository {
  final SupabaseClient _client;

  ListingRepository(this._client);

  /// Fetch all active listings with host info, filtered by optional params.
  Future<List<Listing>> listListings({
    ListingCategory? category,
    String? query,
    int? minPriceCents,
    int? maxPriceCents,
    bool? layerAOnly,
    int limit = 50,
  }) async {
    // Build base query
    List<Map<String, dynamic>> res;

    if (category != null) {
      res = await _client
          .from('listings')
          .select('''
            *,
            profiles:host_id (
              display_name,
              avatar_url,
              is_verified,
              license_no
            )
          ''')
          .eq('is_active', true)
          .eq('category', category.name)
          .order('created_at', ascending: false)
          .limit(limit);
    } else {
      res = await _client
          .from('listings')
          .select('''
            *,
            profiles:host_id (
              display_name,
              avatar_url,
              is_verified,
              license_no
            )
          ''')
          .eq('is_active', true)
          .order('created_at', ascending: false)
          .limit(limit);
    }

    var listings = res.map((e) => _listingFromJson(e)).toList();

    // Client-side filtering for text/price/layer
    if (query != null && query.isNotEmpty) {
      final qLower = query.toLowerCase();
      listings = listings
          .where(
            (l) =>
                l.title.toLowerCase().contains(qLower) ||
                l.description.toLowerCase().contains(qLower),
          )
          .toList();
    }

    if (minPriceCents != null) {
      listings = listings.where((l) => l.priceCents >= minPriceCents).toList();
    }

    if (maxPriceCents != null) {
      listings = listings.where((l) => l.priceCents <= maxPriceCents).toList();
    }

    if (layerAOnly == true) {
      listings = listings.where((l) => l.isLayerA).toList();
    }

    return listings;
  }

  /// Get a single listing by ID.
  Future<Listing?> getListing(String id) async {
    final res = await _client
        .from('listings')
        .select('''
          *,
          profiles:host_id (
            display_name,
            avatar_url,
            is_verified,
            license_no
          )
        ''')
        .eq('id', id)
        .maybeSingle();
    if (res == null) return null;
    return _listingFromJson(res);
  }

  /// Get listings owned by a host.
  Future<List<Listing>> getHostListings(String hostId) async {
    final res = await _client
        .from('listings')
        .select('''
          *,
          profiles:host_id (
            display_name,
            avatar_url,
            is_verified,
            license_no
          )
        ''')
        .eq('host_id', hostId)
        .order('created_at', ascending: false);
    return res.map((e) => _listingFromJson(e)).toList();
  }

  /// Create a new listing.
  Future<Listing> createListing({
    required String hostId,
    required String title,
    required String description,
    required ListingCategory category,
    required ListingFormat format,
    required int priceCents,
    required int deliveryDays,
    required int revisions,
    String? coverImageUrl,
  }) async {
    final profile = await _client
        .from('profiles')
        .select('is_host')
        .eq('id', hostId)
        .maybeSingle();
    if (profile?['is_host'] != true) {
      throw StateError('buyer accounts cannot publish listings');
    }

    final data = {
      'host_id': hostId,
      'title': title,
      'description': description,
      'category': category.name,
      'format': _formatToString(format),
      'price_cents': priceCents,
      'delivery_days': deliveryDays,
      'revisions': revisions,
      'cover_image_url': coverImageUrl,
    };

    final res = await _client.from('listings').insert(data).select().single();
    return _listingFromJson(res);
  }

  /// Update a listing.
  Future<Listing> updateListing({
    required String id,
    String? title,
    String? description,
    ListingCategory? category,
    ListingFormat? format,
    int? priceCents,
    int? deliveryDays,
    int? revisions,
    String? coverImageUrl,
    bool? isActive,
  }) async {
    final data = <String, dynamic>{};
    if (title != null) data['title'] = title;
    if (description != null) data['description'] = description;
    if (category != null) data['category'] = category.name;
    if (format != null) data['format'] = _formatToString(format);
    if (priceCents != null) data['price_cents'] = priceCents;
    if (deliveryDays != null) data['delivery_days'] = deliveryDays;
    if (revisions != null) data['revisions'] = revisions;
    if (coverImageUrl != null) data['cover_image_url'] = coverImageUrl;
    if (isActive != null) data['is_active'] = isActive;

    final res = await _client
        .from('listings')
        .update(data)
        .eq('id', id)
        .select()
        .single();
    return _listingFromJson(res);
  }

  /// Delete a listing.
  Future<void> deleteListing(String id) async {
    await _client.from('listings').delete().eq('id', id);
  }

  Listing _listingFromJson(Map<String, dynamic> json) {
    final host = json['profiles'] as Map<String, dynamic>?;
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
      hostDisplayName: host?['display_name'] as String?,
      hostAvatarUrl: host?['avatar_url'] as String?,
      hostIsVerified: host?['is_verified'] as bool?,
      hostLicenseNo: host?['license_no'] as String?,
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

  static String _formatToString(ListingFormat format) {
    switch (format) {
      case ListingFormat.online:
        return 'online';
      case ListingFormat.inPerson:
        return 'in_person';
      case ListingFormat.deliverable:
        return 'deliverable';
    }
  }
}
