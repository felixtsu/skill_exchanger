import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/order_message.dart';

class OrderMessageRepository {
  final SupabaseClient _client;

  OrderMessageRepository(this._client);

  Future<List<OrderMessage>> getMessages(String orderId) async {
    final res = await _client
        .from('order_messages')
        .select('''
          *,
          profiles_sender:sender_id (display_name)
        ''')
        .eq('order_id', orderId)
        .order('created_at', ascending: true)
        .order('id', ascending: true);
    return res.map(OrderMessage.fromJson).toList();
  }

  Future<OrderMessage> sendMessage({
    required String orderId,
    required String senderId,
    required String body,
  }) async {
    final res = await _client
        .from('order_messages')
        .insert({'order_id': orderId, 'sender_id': senderId, 'body': body})
        .select('''
          *,
          profiles_sender:sender_id (display_name)
        ''')
        .single();
    return OrderMessage.fromJson(res);
  }
}
