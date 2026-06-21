import 'package:equatable/equatable.dart';

class OrderMessage extends Equatable {
  final String id;
  final String orderId;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final String? senderDisplayName;

  const OrderMessage({
    required this.id,
    required this.orderId,
    required this.senderId,
    required this.body,
    required this.createdAt,
    this.senderDisplayName,
  });

  factory OrderMessage.fromJson(Map<String, dynamic> json) {
    final sender = json['profiles_sender'] as Map<String, dynamic>?;
    return OrderMessage(
      id: json['id'] as String,
      orderId: json['order_id'] as String,
      senderId: json['sender_id'] as String,
      body: json['body'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      senderDisplayName: sender?['display_name'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, orderId, senderId, body, createdAt];
}
