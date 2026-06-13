import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/payout.dart';

class PayoutRepository {
  final SupabaseClient _client;

  PayoutRepository(this._client);

  /// Get all payouts for the current host.
  Future<List<Payout>> getMyPayouts(String hostId) async {
    final res = await _client
        .from('payouts')
        .select('''
          *,
          orders:order_id (
            listing_id,
            listings:listing_id (title)
          )
        ''')
        .eq('host_id', hostId)
        .order('created_at', ascending: false);
    return res.map((e) => _payoutFromJson(e)).toList();
  }

  /// Get a single payout by ID.
  Future<Payout?> getPayout(String id) async {
    final res = await _client
        .from('payouts')
        .select('''
          *,
          orders:order_id (listing_id, listings:listing_id (title))
        ''')
        .eq('id', id)
        .maybeSingle();
    if (res == null) return null;
    return _payoutFromJson(res);
  }

  /// Get total released amount for a host.
  Future<int> getTotalReleased(String hostId) async {
    final res = await _client
        .from('payouts')
        .select('amount_cents')
        .eq('host_id', hostId)
        .eq('status', 'released');

    int total = 0;
    for (final row in res) {
      total += row['amount_cents'] as int;
    }
    return total;
  }

  Payout _payoutFromJson(Map<String, dynamic> json) {
    final order = json['orders'] as Map<String, dynamic>?;
    final listing = order?['listings'] as Map<String, dynamic>?;

    return Payout(
      id: json['id'] as String,
      orderId: json['order_id'] as String,
      hostId: json['host_id'] as String,
      amountCents: json['amount_cents'] as int,
      platformFeeCents: json['platform_fee_cents'] as int,
      status: _parseStatus(json['status'] as String),
      releasedAt: json['released_at'] != null
          ? DateTime.parse(json['released_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      listingTitle: listing?['title'] as String?,
    );
  }

  static PayoutStatus _parseStatus(String value) {
    switch (value) {
      case 'pending':
        return PayoutStatus.pending;
      case 'released':
        return PayoutStatus.released;
      case 'held':
        return PayoutStatus.held;
      default:
        return PayoutStatus.pending;
    }
  }
}
