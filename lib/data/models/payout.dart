import 'package:equatable/equatable.dart';

enum PayoutStatus { pending, released, held }

class Payout extends Equatable {
  final String id;
  final String orderId;
  final String hostId;
  final int amountCents;
  final int platformFeeCents;
  final String currency;
  final PayoutStatus status;
  final DateTime? releasedAt;
  final DateTime? withdrawalRequestedAt;
  final String? stripeAccountId;
  final String? stripeTransferId;
  final String? stripeTransferStatus;
  final String? failureReason;
  final DateTime createdAt;

  // Joined fields
  final String? hostDisplayName;
  final String? listingTitle;

  const Payout({
    required this.id,
    required this.orderId,
    required this.hostId,
    required this.amountCents,
    required this.platformFeeCents,
    this.currency = 'HKD',
    required this.status,
    this.releasedAt,
    this.withdrawalRequestedAt,
    this.stripeAccountId,
    this.stripeTransferId,
    this.stripeTransferStatus,
    this.failureReason,
    required this.createdAt,
    this.hostDisplayName,
    this.listingTitle,
  });

  String get amountDisplay => 'HK\$${(amountCents / 100).toStringAsFixed(0)}';
  String get platformFeeDisplay =>
      'HK\$${(platformFeeCents / 100).toStringAsFixed(0)}';

  factory Payout.fromJson(Map<String, dynamic> json) {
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
      hostDisplayName: json['host_display_name'] as String?,
      listingTitle: json['listing_title'] as String?,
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

  String get statusLabel {
    switch (status) {
      case PayoutStatus.pending:
        return '可提現';
      case PayoutStatus.released:
        return '已轉出';
      case PayoutStatus.held:
        return '暫停放款';
    }
  }

  @override
  List<Object?> get props => [
    id,
    orderId,
    hostId,
    amountCents,
    platformFeeCents,
    currency,
    status,
    releasedAt,
    withdrawalRequestedAt,
    stripeAccountId,
    stripeTransferId,
    stripeTransferStatus,
    failureReason,
    createdAt,
  ];
}
