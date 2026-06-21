import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/payout.dart';

class PayoutSummary {
  final int availableCents;
  final int paidOutCents;
  final int heldCents;
  final int pendingCount;

  const PayoutSummary({
    required this.availableCents,
    required this.paidOutCents,
    required this.heldCents,
    required this.pendingCount,
  });

  factory PayoutSummary.fromJson(Map<String, dynamic> json) {
    int asInt(Object? value) => value is int
        ? value
        : value is num
        ? value.toInt()
        : int.tryParse(value?.toString() ?? '') ?? 0;

    return PayoutSummary(
      availableCents: asInt(json['available_cents']),
      paidOutCents: asInt(json['paid_out_cents']),
      heldCents: asInt(json['held_cents']),
      pendingCount: asInt(json['pending_count']),
    );
  }
}

class StripeConnectResult {
  final String status;
  final String? url;
  final bool payoutsEnabled;

  const StripeConnectResult({
    required this.status,
    this.url,
    required this.payoutsEnabled,
  });

  factory StripeConnectResult.fromJson(Map<dynamic, dynamic> json) {
    return StripeConnectResult(
      status: json['status'] as String? ?? 'requires_onboarding',
      url: json['url'] as String?,
      payoutsEnabled: json['payouts_enabled'] as bool? ?? false,
    );
  }
}

class WithdrawalResult {
  final int amountCents;
  final int payoutCount;
  final String? stripeTransferId;

  const WithdrawalResult({
    required this.amountCents,
    required this.payoutCount,
    this.stripeTransferId,
  });

  factory WithdrawalResult.fromJson(Map<dynamic, dynamic> json) {
    return WithdrawalResult(
      amountCents: json['amount_cents'] as int? ?? 0,
      payoutCount: json['payout_count'] as int? ?? 0,
      stripeTransferId: json['stripe_transfer_id'] as String?,
    );
  }
}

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

  /// Get seller balance buckets.
  Future<PayoutSummary> getSummary(String hostId) async {
    final res = await _client.rpc(
      'seller_payout_summary',
      params: {'p_host_id': hostId},
    );
    if (res is List && res.isNotEmpty) {
      return PayoutSummary.fromJson(res.first as Map<String, dynamic>);
    }
    if (res is Map<String, dynamic>) {
      return PayoutSummary.fromJson(res);
    }
    return const PayoutSummary(
      availableCents: 0,
      paidOutCents: 0,
      heldCents: 0,
      pendingCount: 0,
    );
  }

  /// Create or refresh the seller's Stripe Connect onboarding link.
  Future<StripeConnectResult> setupStripeConnect() async {
    try {
      final res = await _client.functions.invoke('setup-stripe-connect');
      final data = res.data;
      if (data is! Map) {
        throw Exception('Stripe Connect setup did not return JSON');
      }
      return StripeConnectResult.fromJson(data);
    } on FunctionException catch (error) {
      final details = error.details;
      final serverError = details is Map
          ? '${details['error'] ?? ''} ${details['detail'] ?? ''}'.trim()
          : details.toString();
      if (serverError.contains('signed up for Connect')) {
        throw Exception(
          'Stripe Sandbox 平台尚未啟用 Connect。請由平台管理員先到 '
          'dashboard.stripe.com/connect 完成一次啟用設定。',
        );
      }
      throw Exception(
        serverError.isEmpty ? 'Stripe Connect 設定失敗' : serverError,
      );
    }
  }

  /// Create a short-lived, account-specific Stripe Express Dashboard link.
  Future<String> createStripeDashboardLink() async {
    try {
      final res = await _client.functions.invoke(
        'create-connect-dashboard-link',
      );
      final data = res.data;
      if (data is Map && data['url'] is String) {
        return data['url'] as String;
      }
      throw Exception('Stripe 未有回傳 Dashboard 連結');
    } on FunctionException catch (error) {
      final details = error.details;
      final serverError = details is Map
          ? '${details['error'] ?? ''} ${details['detail'] ?? ''}'.trim()
          : details.toString();
      throw Exception(
        serverError.isEmpty ? '未能開啟 Stripe Dashboard' : serverError,
      );
    }
  }

  /// Transfer all available completed-order earnings to the seller.
  Future<WithdrawalResult> requestWithdrawal() async {
    final res = await _client.functions.invoke('request-payout');
    final data = res.data;
    if (data is! Map) {
      throw Exception('Stripe payout request did not return JSON');
    }
    return WithdrawalResult.fromJson(data);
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
      currency: json['currency'] as String? ?? 'HKD',
      status: _parseStatus(json['status'] as String),
      releasedAt: json['released_at'] != null
          ? DateTime.parse(json['released_at'] as String)
          : null,
      withdrawalRequestedAt: json['withdrawal_requested_at'] != null
          ? DateTime.parse(json['withdrawal_requested_at'] as String)
          : null,
      stripeAccountId: json['stripe_account_id'] as String?,
      stripeTransferId: json['stripe_transfer_id'] as String?,
      stripeTransferStatus: json['stripe_transfer_status'] as String?,
      failureReason: json['failure_reason'] as String?,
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
