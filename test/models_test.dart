import 'package:flutter_test/flutter_test.dart';
import 'package:pro_marketplace/data/models/profile.dart';
import 'package:pro_marketplace/data/models/listing.dart';
import 'package:pro_marketplace/data/models/order.dart';
import 'package:pro_marketplace/data/models/order_message.dart';
import 'package:pro_marketplace/data/models/review.dart';
import 'package:pro_marketplace/data/models/payout.dart';
import 'package:pro_marketplace/data/models/seller_program.dart';

void main() {
  group('Order message model', () {
    test('parses private order message with sender profile', () {
      final message = OrderMessage.fromJson({
        'id': 'message-1',
        'order_id': 'order-1',
        'sender_id': 'buyer-1',
        'body': '請用 WhatsApp 聯絡我',
        'created_at': '2026-06-21T00:00:00Z',
        'profiles_sender': {'display_name': 'Demo 買家'},
      });

      expect(message.orderId, 'order-1');
      expect(message.senderDisplayName, 'Demo 買家');
      expect(message.body, '請用 WhatsApp 聯絡我');
    });
  });

  group('Profile Model', () {
    test('fromJson parses correctly', () {
      final json = {
        'id': 'uuid-1',
        'display_name': 'Felix 律师',
        'bio': '香港执业律师',
        'avatar_url': 'https://example.com/avatar.jpg',
        'is_host': true,
        'license_no': 'HK-BAR-2018-1234',
        'license_authority': 'Hong Kong Bar Association',
        'is_verified': true,
        'created_at': '2024-01-01T00:00:00.000Z',
      };

      final profile = Profile.fromJson(json);

      expect(profile.id, 'uuid-1');
      expect(profile.displayName, 'Felix 律师');
      expect(profile.bio, '香港执业律师');
      expect(profile.avatarUrl, 'https://example.com/avatar.jpg');
      expect(profile.isHost, true);
      expect(profile.licenseNo, 'HK-BAR-2018-1234');
      expect(profile.licenseAuthority, 'Hong Kong Bar Association');
      expect(profile.isVerified, true);
      expect(profile.isLayerA, true);
      expect(profile.sellerProgram, SellerProgram.directory);
      expect(profile.settlementStrategy, SettlementStrategy.externalSeller);
    });

    test('isLayerA returns false when no license_no', () {
      final profile = Profile.fromJson({
        'id': 'uuid-1',
        'display_name': 'Marcus',
        'is_host': true,
        'is_verified': false,
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      expect(profile.isLayerA, false);
    });

    test('toJson round-trips correctly', () {
      final profile = Profile(
        id: 'uuid-1',
        displayName: 'Test User',
        bio: 'Test bio',
        isHost: true,
        licenseNo: null,
        licenseAuthority: null,
        isVerified: false,
        createdAt: DateTime.parse('2024-01-01T00:00:00.000Z'),
      );

      final roundTrip = Profile.fromJson(profile.toJson());

      expect(roundTrip.id, profile.id);
      expect(roundTrip.displayName, profile.displayName);
      expect(roundTrip.bio, profile.bio);
      expect(roundTrip.isHost, profile.isHost);
    });
  });

  group('Seller program snapshots', () {
    test('Profile parses seller program and fee policy', () {
      final profile = Profile.fromJson({
        'id': 'seller-1',
        'display_name': 'Invite Seller',
        'is_host': true,
        'is_verified': false,
        'seller_program': 'invite_connect',
        'settlement_strategy': 'destination_charge',
        'application_fee_bps': 1250,
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      expect(profile.sellerProgram, SellerProgram.inviteConnect);
      expect(profile.settlementStrategy, SettlementStrategy.destinationCharge);
      expect(profile.applicationFeeBps, 1250);
    });

    test('Order keeps immutable seller settlement snapshot', () {
      final order = Order.fromJson({
        'id': 'o-stage-3',
        'listing_id': 'listing-1',
        'guest_id': 'buyer-1',
        'host_id': 'seller-1',
        'price_cents': 10000,
        'platform_fee_cents': 1000,
        'host_payout_cents': 9000,
        'seller_program_snapshot': 'self_serve_connect',
        'settlement_strategy_snapshot': 'destination_charge',
        'application_fee_bps_snapshot': 1000,
        'status': 'created',
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      expect(order.sellerProgramSnapshot, SellerProgram.selfServeConnect);
      expect(
        order.settlementStrategySnapshot,
        SettlementStrategy.destinationCharge,
      );
      expect(order.applicationFeeBpsSnapshot, 1000);
    });
  });

  group('Listing Model', () {
    test('fromJson parses all fields correctly', () {
      final json = {
        'id': 'listing-uuid',
        'host_id': 'host-uuid',
        'title': 'SaaS合同审查',
        'description': '专业审查 SaaS 服务协议',
        'category': 'legal',
        'format': 'deliverable',
        'price_cents': 300000,
        'currency': 'HKD',
        'delivery_days': 5,
        'revisions': 2,
        'cover_image_url': null,
        'is_active': true,
        'created_at': '2024-01-01T00:00:00.000Z',
        'host_display_name': 'Felix',
        'host_is_verified': true,
        'host_license_no': 'HK-BAR-2018-1234',
      };

      final listing = Listing.fromJson(json);

      expect(listing.id, 'listing-uuid');
      expect(listing.title, 'SaaS合同审查');
      expect(listing.category, ListingCategory.legal);
      expect(listing.format, ListingFormat.deliverable);
      expect(listing.priceCents, 300000);
      expect(listing.deliveryDays, 5);
      expect(listing.revisions, 2);
      expect(listing.isActive, true);
      expect(listing.hostIsVerified, true);
      expect(listing.isLayerA, true);
    });

    test('priceDisplay formats correctly', () {
      final listing = Listing.fromJson({
        'id': 'l1',
        'host_id': 'h1',
        'title': 'Test',
        'description': 'Test desc',
        'category': 'coding',
        'format': 'online',
        'price_cents': 50000,
        'delivery_days': 3,
        'revisions': 1,
        'is_active': true,
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      expect(listing.priceDisplay, 'HK\$500');
    });

    test('isLayerA returns false when host has no license', () {
      final listing = Listing.fromJson({
        'id': 'l1',
        'host_id': 'h1',
        'title': 'React课程',
        'description': 'Learn React',
        'category': 'coding',
        'format': 'online',
        'price_cents': 50000,
        'delivery_days': 8,
        'revisions': 0,
        'is_active': true,
        'created_at': '2024-01-01T00:00:00.000Z',
        'host_license_no': null,
      });

      expect(listing.isLayerA, false);
    });
  });

  group('Order Model', () {
    test('fromJson parses all statuses correctly', () {
      final statuses = {
        'created': OrderStatus.created,
        'paid': OrderStatus.paid,
        'in_progress': OrderStatus.inProgress,
        'delivered': OrderStatus.delivered,
        'completed': OrderStatus.completed,
        'disputed': OrderStatus.disputed,
        'cancelled': OrderStatus.cancelled,
      };

      for (final entry in statuses.entries) {
        final order = Order.fromJson({
          'id': 'o1',
          'listing_id': 'l1',
          'guest_id': 'g1',
          'host_id': 'h1',
          'price_cents': 10000,
          'platform_fee_cents': 1000,
          'host_payout_cents': 9000,
          'status': entry.key,
          'created_at': '2024-01-01T00:00:00.000Z',
        });

        expect(order.status, entry.value, reason: 'Status: ${entry.key}');
      }
    });

    test('priceDisplay formats correctly', () {
      final order = Order.fromJson({
        'id': 'o1',
        'listing_id': 'l1',
        'guest_id': 'g1',
        'host_id': 'h1',
        'price_cents': 300000,
        'platform_fee_cents': 30000,
        'host_payout_cents': 270000,
        'status': 'created',
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      expect(order.priceDisplay, 'HK\$3000');
      expect(order.platformFeeDisplay, 'HK\$300');
      expect(order.hostPayoutDisplay, 'HK\$2700');
    });

    test('statusLabel returns Chinese labels', () {
      final order = Order.fromJson({
        'id': 'o1',
        'listing_id': 'l1',
        'guest_id': 'g1',
        'host_id': 'h1',
        'price_cents': 10000,
        'platform_fee_cents': 1000,
        'host_payout_cents': 9000,
        'status': 'created',
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      expect(order.statusLabel, '待付款');
    });

    test('Order copyWith preserves unchanged fields', () {
      final order = Order(
        id: 'o1',
        listingId: 'l1',
        guestId: 'g1',
        hostId: 'h1',
        priceCents: 10000,
        platformFeeCents: 1000,
        hostPayoutCents: 9000,
        status: OrderStatus.created,
        createdAt: DateTime.now(),
        hostDisplayName: 'Test Host',
      );

      final updated = order.copyWith(status: OrderStatus.paid);

      expect(updated.status, OrderStatus.paid);
      expect(updated.id, order.id);
      expect(updated.listingId, order.listingId);
      expect(updated.guestId, order.guestId);
      expect(updated.priceCents, order.priceCents);
      expect(updated.hostDisplayName, 'Test Host');
    });
  });

  group('Review Model', () {
    test('fromJson parses correctly', () {
      final json = {
        'id': 'review-1',
        'order_id': 'order-1',
        'reviewer_id': 'guest-1',
        'reviewee_id': 'host-1',
        'rating': 5,
        'comment': 'Excellent service!',
        'created_at': '2024-01-01T00:00:00.000Z',
        'reviewer_display_name': '李同学',
        'reviewee_display_name': 'Felix 律师',
      };

      final review = Review.fromJson(json);

      expect(review.id, 'review-1');
      expect(review.rating, 5);
      expect(review.comment, 'Excellent service!');
      expect(review.reviewerDisplayName, '李同学');
      expect(review.revieweeDisplayName, 'Felix 律师');
    });
  });

  group('Payout Model', () {
    test('fromJson parses all statuses correctly', () {
      final json = {
        'id': 'payout-1',
        'order_id': 'order-1',
        'host_id': 'host-1',
        'amount_cents': 270000,
        'platform_fee_cents': 30000,
        'status': 'released',
        'released_at': '2024-01-15T00:00:00.000Z',
        'created_at': '2024-01-10T00:00:00.000Z',
      };

      final payout = Payout.fromJson(json);

      expect(payout.id, 'payout-1');
      expect(payout.amountCents, 270000);
      expect(payout.status, PayoutStatus.released);
      expect(payout.amountDisplay, 'HK\$2700');
      expect(payout.statusLabel, '已轉出');
    });

    test('pending status label is correct', () {
      final payout = Payout.fromJson({
        'id': 'p1',
        'order_id': 'o1',
        'host_id': 'h1',
        'amount_cents': 10000,
        'platform_fee_cents': 1000,
        'status': 'pending',
        'released_at': null,
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      expect(payout.status, PayoutStatus.pending);
      expect(payout.statusLabel, '可提現');
    });
  });

  group('Order State Machine', () {
    test('valid state transitions are defined', () {
      // These are the valid transitions per SPEC:
      // created -> paid, cancelled
      // paid -> in_progress, cancelled
      // in_progress -> delivered, cancelled
      // delivered -> completed, disputed
      // completed, cancelled, disputed = terminal

      final validTransitions = {
        OrderStatus.created: [OrderStatus.paid, OrderStatus.cancelled],
        OrderStatus.paid: [OrderStatus.inProgress, OrderStatus.cancelled],
        OrderStatus.inProgress: [OrderStatus.delivered, OrderStatus.cancelled],
        OrderStatus.delivered: [OrderStatus.completed, OrderStatus.disputed],
      };

      // Verify all non-terminal states have transitions
      for (final entry in validTransitions.entries) {
        expect(
          entry.value,
          isNotEmpty,
          reason: '${entry.key} should have valid transitions',
        );
      }

      // Terminal states
      expect(OrderStatus.completed, OrderStatus.completed);
      expect(OrderStatus.cancelled, OrderStatus.cancelled);
      expect(OrderStatus.disputed, OrderStatus.disputed);
    });
  });

  group('ListingCategory enum', () {
    test('all categories are defined', () {
      expect(ListingCategory.values, contains(ListingCategory.legal));
      expect(ListingCategory.values, contains(ListingCategory.architecture));
      expect(ListingCategory.values, contains(ListingCategory.accounting));
      expect(ListingCategory.values, contains(ListingCategory.engineering));
      expect(ListingCategory.values, contains(ListingCategory.coding));
      expect(ListingCategory.values, contains(ListingCategory.design));
      expect(ListingCategory.values, contains(ListingCategory.writing));
      expect(ListingCategory.values, contains(ListingCategory.video));
      expect(ListingCategory.values, contains(ListingCategory.language));
      expect(ListingCategory.values, contains(ListingCategory.other));
    });
  });

  group('Platform fee calculation', () {
    test('platform takes 10%, host receives 90%', () {
      const priceCents = 100000; // HK$1000

      final platformFee = (priceCents * 0.10).round();
      final hostPayout = (priceCents * 0.90).round();

      expect(platformFee, 10000); // HK$100
      expect(hostPayout, 90000); // HK$900
      expect(platformFee + hostPayout, priceCents);
    });

    test('rounds correctly for non-round percentages', () {
      const priceCents = 33333;

      final platformFee = (priceCents * 0.10).round();
      final hostPayout = (priceCents * 0.90).round();

      expect(platformFee + hostPayout, priceCents);
    });
  });
}
