import 'package:flutter/material.dart';
import '../data/models/order.dart';

class OrderStatusBadge extends StatelessWidget {
  final OrderStatus status;
  final bool large;
  final String? labelOverride;

  const OrderStatusBadge({
    super.key,
    required this.status,
    this.large = false,
    this.labelOverride,
  });

  @override
  Widget build(BuildContext context) {
    final (color, bg, label) = _config();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 12 : 8,
        vertical: large ? 6 : 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        labelOverride ?? label,
        style: TextStyle(
          color: color,
          fontSize: large ? 14 : 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  (Color, Color, String) _config() {
    switch (status) {
      case OrderStatus.created:
        return (Colors.orange.shade800, Colors.orange.shade50, '待付款');
      case OrderStatus.paid:
        return (Colors.blue.shade800, Colors.blue.shade50, '已付款');
      case OrderStatus.inProgress:
        return (Colors.purple.shade800, Colors.purple.shade50, '進行中');
      case OrderStatus.delivered:
        return (Colors.teal.shade800, Colors.teal.shade50, '已交付');
      case OrderStatus.completed:
        return (Colors.green.shade800, Colors.green.shade50, '已完成');
      case OrderStatus.disputed:
        return (Colors.red.shade800, Colors.red.shade50, '爭議中');
      case OrderStatus.cancelled:
        return (Colors.grey.shade700, Colors.grey.shade100, '已取消');
    }
  }
}
