import 'package:equatable/equatable.dart';

enum PayoutStatus { pending, released, held }

class Payout extends Equatable {
  final String id;
  final String orderId;
  final String hostId;
  final int amountCents;
  final int platformFeeCents;
  final PayoutStatus status;
  final DateTime? releasedAt;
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
    required this.status,
    this.releasedAt,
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
      status: _parseStatus(json['status'] as String),
      releasedAt: json['released_at'] != null
          ? DateTime.parse(json['released_at'] as String)
          : null,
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
        return '待放款';
      case PayoutStatus.released:
        return '已放款';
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
    status,
    releasedAt,
    createdAt,
  ];
}
