import 'package:equatable/equatable.dart';
import 'seller_program.dart';

enum OrderStatus {
  created,
  paid,
  inProgress,
  delivered,
  completed,
  disputed,
  cancelled,
}

class Order extends Equatable {
  final String id;
  final String listingId;
  final String guestId;
  final String hostId;
  final int priceCents;
  final int platformFeeCents;
  final int hostPayoutCents;
  final SellerProgram sellerProgramSnapshot;
  final SettlementStrategy settlementStrategySnapshot;
  final int applicationFeeBpsSnapshot;
  final OrderStatus status;
  final DateTime createdAt;
  final DateTime? paidAt;
  final DateTime? deliveredAt;
  final DateTime? completedAt;
  final String? deliverableUrl;
  final String? deliverableNote;
  final String? stripeCheckoutSessionId;
  final String? stripePaymentIntentId;
  final String? stripePaymentStatus;

  // Joined fields
  final String? listingTitle;
  final String? listingCategory;
  final String? guestDisplayName;
  final String? hostDisplayName;

  const Order({
    required this.id,
    required this.listingId,
    required this.guestId,
    required this.hostId,
    required this.priceCents,
    required this.platformFeeCents,
    required this.hostPayoutCents,
    this.sellerProgramSnapshot = SellerProgram.directory,
    this.settlementStrategySnapshot = SettlementStrategy.externalSeller,
    this.applicationFeeBpsSnapshot = 0,
    required this.status,
    required this.createdAt,
    this.paidAt,
    this.deliveredAt,
    this.completedAt,
    this.deliverableUrl,
    this.deliverableNote,
    this.stripeCheckoutSessionId,
    this.stripePaymentIntentId,
    this.stripePaymentStatus,
    this.listingTitle,
    this.listingCategory,
    this.guestDisplayName,
    this.hostDisplayName,
  });

  String get priceDisplay => 'HK\$${(priceCents / 100).toStringAsFixed(0)}';
  String get hostPayoutDisplay =>
      'HK\$${(hostPayoutCents / 100).toStringAsFixed(0)}';
  String get platformFeeDisplay =>
      'HK\$${(platformFeeCents / 100).toStringAsFixed(0)}';

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as String,
      listingId: json['listing_id'] as String,
      guestId: json['guest_id'] as String,
      hostId: json['host_id'] as String,
      priceCents: json['price_cents'] as int,
      platformFeeCents: json['platform_fee_cents'] as int,
      hostPayoutCents: json['host_payout_cents'] as int,
      sellerProgramSnapshot: SellerProgramValue.parse(
        json['seller_program_snapshot'] as String?,
      ),
      settlementStrategySnapshot: SettlementStrategyValue.parse(
        json['settlement_strategy_snapshot'] as String?,
      ),
      applicationFeeBpsSnapshot:
          json['application_fee_bps_snapshot'] as int? ?? 0,
      status: _parseStatus(json['status'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      paidAt: json['paid_at'] != null
          ? DateTime.parse(json['paid_at'] as String)
          : null,
      deliveredAt: json['delivered_at'] != null
          ? DateTime.parse(json['delivered_at'] as String)
          : null,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      deliverableUrl: json['deliverable_url'] as String?,
      deliverableNote: json['deliverable_note'] as String?,
      stripeCheckoutSessionId: json['stripe_checkout_session_id'] as String?,
      stripePaymentIntentId: json['stripe_payment_intent_id'] as String?,
      stripePaymentStatus: json['stripe_payment_status'] as String?,
      listingTitle: json['listing_title'] as String?,
      listingCategory: json['listing_category'] as String?,
      guestDisplayName: json['guest_display_name'] as String?,
      hostDisplayName: json['host_display_name'] as String?,
    );
  }

  static OrderStatus _parseStatus(String value) {
    switch (value) {
      case 'created':
        return OrderStatus.created;
      case 'paid':
        return OrderStatus.paid;
      case 'in_progress':
        return OrderStatus.inProgress;
      case 'delivered':
        return OrderStatus.delivered;
      case 'completed':
        return OrderStatus.completed;
      case 'disputed':
        return OrderStatus.disputed;
      case 'cancelled':
        return OrderStatus.cancelled;
      default:
        return OrderStatus.created;
    }
  }

  String get statusString {
    switch (status) {
      case OrderStatus.created:
        return 'created';
      case OrderStatus.paid:
        return 'paid';
      case OrderStatus.inProgress:
        return 'in_progress';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.completed:
        return 'completed';
      case OrderStatus.disputed:
        return 'disputed';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }

  /// Returns human-readable status label
  String get statusLabel {
    switch (status) {
      case OrderStatus.created:
        return '待付款';
      case OrderStatus.paid:
        return '已付款（待接單）';
      case OrderStatus.inProgress:
        return '進行中';
      case OrderStatus.delivered:
        return '已交付（待驗收）';
      case OrderStatus.completed:
        return '已完成';
      case OrderStatus.disputed:
        return '爭議中';
      case OrderStatus.cancelled:
        return '已取消';
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'listing_id': listingId,
      'guest_id': guestId,
      'host_id': hostId,
      'price_cents': priceCents,
      'platform_fee_cents': platformFeeCents,
      'host_payout_cents': hostPayoutCents,
      'seller_program_snapshot': sellerProgramSnapshot.dbValue,
      'settlement_strategy_snapshot': settlementStrategySnapshot.dbValue,
      'application_fee_bps_snapshot': applicationFeeBpsSnapshot,
      'status': statusString,
      'created_at': createdAt.toIso8601String(),
      'paid_at': paidAt?.toIso8601String(),
      'delivered_at': deliveredAt?.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'deliverable_url': deliverableUrl,
      'deliverable_note': deliverableNote,
      'stripe_checkout_session_id': stripeCheckoutSessionId,
      'stripe_payment_intent_id': stripePaymentIntentId,
      'stripe_payment_status': stripePaymentStatus,
    };
  }

  Order copyWith({
    String? id,
    String? listingId,
    String? guestId,
    String? hostId,
    int? priceCents,
    int? platformFeeCents,
    int? hostPayoutCents,
    SellerProgram? sellerProgramSnapshot,
    SettlementStrategy? settlementStrategySnapshot,
    int? applicationFeeBpsSnapshot,
    OrderStatus? status,
    DateTime? createdAt,
    DateTime? paidAt,
    DateTime? deliveredAt,
    DateTime? completedAt,
    String? deliverableUrl,
    String? deliverableNote,
    String? stripeCheckoutSessionId,
    String? stripePaymentIntentId,
    String? stripePaymentStatus,
    String? listingTitle,
    String? listingCategory,
    String? guestDisplayName,
    String? hostDisplayName,
  }) {
    return Order(
      id: id ?? this.id,
      listingId: listingId ?? this.listingId,
      guestId: guestId ?? this.guestId,
      hostId: hostId ?? this.hostId,
      priceCents: priceCents ?? this.priceCents,
      platformFeeCents: platformFeeCents ?? this.platformFeeCents,
      hostPayoutCents: hostPayoutCents ?? this.hostPayoutCents,
      sellerProgramSnapshot:
          sellerProgramSnapshot ?? this.sellerProgramSnapshot,
      settlementStrategySnapshot:
          settlementStrategySnapshot ?? this.settlementStrategySnapshot,
      applicationFeeBpsSnapshot:
          applicationFeeBpsSnapshot ?? this.applicationFeeBpsSnapshot,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      paidAt: paidAt ?? this.paidAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      completedAt: completedAt ?? this.completedAt,
      deliverableUrl: deliverableUrl ?? this.deliverableUrl,
      deliverableNote: deliverableNote ?? this.deliverableNote,
      stripeCheckoutSessionId:
          stripeCheckoutSessionId ?? this.stripeCheckoutSessionId,
      stripePaymentIntentId:
          stripePaymentIntentId ?? this.stripePaymentIntentId,
      stripePaymentStatus: stripePaymentStatus ?? this.stripePaymentStatus,
      listingTitle: listingTitle ?? this.listingTitle,
      listingCategory: listingCategory ?? this.listingCategory,
      guestDisplayName: guestDisplayName ?? this.guestDisplayName,
      hostDisplayName: hostDisplayName ?? this.hostDisplayName,
    );
  }

  @override
  List<Object?> get props => [
    id,
    listingId,
    guestId,
    hostId,
    priceCents,
    platformFeeCents,
    hostPayoutCents,
    sellerProgramSnapshot,
    settlementStrategySnapshot,
    applicationFeeBpsSnapshot,
    status,
    createdAt,
    paidAt,
    deliveredAt,
    completedAt,
    deliverableUrl,
    deliverableNote,
    stripeCheckoutSessionId,
    stripePaymentIntentId,
    stripePaymentStatus,
  ];
}
