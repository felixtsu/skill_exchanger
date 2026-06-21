import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/order.dart';
import '../models/listing.dart';

class OrderRepository {
  final SupabaseClient _client;

  OrderRepository(this._client);

  /// Create a new order (status: created).
  Future<Order> createOrder(Listing listing, String guestId) async {
    final data = {'listing_id': listing.id, 'guest_id': guestId};

    final res = await _client.from('orders').insert(data).select().single();
    return _orderFromJson(res);
  }

  /// Pay an order (created -> paid). Demo: just update status.
  Future<String> createCheckoutSession(String orderId) async {
    final res = await _client.functions.invoke(
      'create-checkout-session',
      body: {'order_id': orderId},
    );

    final data = res.data;
    if (data is! Map || data['url'] is! String) {
      throw Exception('付款頁面未有回傳付款連結');
    }

    return data['url'] as String;
  }

  /// Host starts working (paid -> in_progress).
  Future<Order> startOrder(String orderId) async {
    final res = await _client
        .from('orders')
        .update({'status': 'in_progress'})
        .eq('id', orderId)
        .select()
        .single();
    return _orderFromJson(res);
  }

  /// Host delivers the work (in_progress -> delivered).
  Future<Order> deliverOrder(
    String orderId,
    String deliverableUrl,
    String? note,
  ) async {
    final res = await _client
        .from('orders')
        .update({
          'status': 'delivered',
          'deliverable_url': deliverableUrl,
          'deliverable_note': note,
          'delivered_at': DateTime.now().toIso8601String(),
        })
        .eq('id', orderId)
        .select()
        .single();
    return _orderFromJson(res);
  }

  /// Guest accepts (delivered -> completed).
  Future<Order> completeOrder(String orderId) async {
    final res = await _client
        .from('orders')
        .update({
          'status': 'completed',
          'completed_at': DateTime.now().toIso8601String(),
        })
        .eq('id', orderId)
        .select()
        .single();
    return _orderFromJson(res);
  }

  /// Cancel an order.
  Future<Order> cancelOrder(String orderId) async {
    final res = await _client
        .from('orders')
        .update({'status': 'cancelled'})
        .eq('id', orderId)
        .select()
        .single();
    return _orderFromJson(res);
  }

  /// Dispute an order (delivered -> disputed).
  Future<Order> disputeOrder(String orderId) async {
    final res = await _client
        .from('orders')
        .update({'status': 'disputed'})
        .eq('id', orderId)
        .select()
        .single();
    return _orderFromJson(res);
  }

  /// Get orders as a guest (my purchases).
  Future<List<Order>> getMyPurchases(String guestId) async {
    final res = await _client
        .from('orders')
        .select('''
          *,
          listings:listing_id (title, category),
          profiles_guest:guest_id (display_name),
          profiles_host:host_id (display_name)
        ''')
        .eq('guest_id', guestId)
        .order('created_at', ascending: false);
    return res.map((e) => _orderFromJson(e)).toList();
  }

  /// Get orders as a host (my sales / incoming).
  Future<List<Order>> getMySales(String hostId) async {
    final res = await _client
        .from('orders')
        .select('''
          *,
          listings:listing_id (title, category),
          profiles_guest:guest_id (display_name),
          profiles_host:host_id (display_name)
        ''')
        .eq('host_id', hostId)
        .order('created_at', ascending: false);
    return res.map((e) => _orderFromJson(e)).toList();
  }

  /// Get a single order by ID.
  Future<Order?> getOrder(String orderId) async {
    final res = await _client
        .from('orders')
        .select('''
          *,
          listings:listing_id (title, category, price_cents, delivery_days),
          profiles_guest:guest_id (display_name),
          profiles_host:host_id (display_name)
        ''')
        .eq('id', orderId)
        .maybeSingle();
    if (res == null) return null;
    return _orderFromJson(res);
  }

  Order _orderFromJson(Map<String, dynamic> json) {
    final listing = json['listings'] as Map<String, dynamic>?;
    final guest = json['profiles_guest'] as Map<String, dynamic>?;
    final host = json['profiles_host'] as Map<String, dynamic>?;

    return Order.fromJson({
      ...json,
      'listing_title': listing?['title'],
      'listing_category': listing?['category'],
      'guest_display_name': guest?['display_name'],
      'host_display_name': host?['display_name'],
    });
  }
}
