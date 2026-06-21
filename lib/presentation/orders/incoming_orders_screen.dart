import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../data/models/order.dart';
import '../../data/models/seller_program.dart';
import '../../widgets/order_status_badge.dart';

/// Shows incoming orders for the current host (same as "My Sales" tab in MyOrdersScreen).
/// Accessible via bottom nav.
class IncomingOrdersScreen extends ConsumerStatefulWidget {
  const IncomingOrdersScreen({super.key});

  @override
  ConsumerState<IncomingOrdersScreen> createState() =>
      _IncomingOrdersScreenState();
}

class _IncomingOrdersScreenState extends ConsumerState<IncomingOrdersScreen> {
  List<Order> _orders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = ref.read(authNotifierProvider);
    if (profile == null) return;

    setState(() => _loading = true);
    try {
      final orderRepo = ref.read(orderRepositoryProvider);
      final orders = await orderRepo.getMySales(profile.id);
      if (mounted) setState(() => _orders = orders);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('接單管理')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final pending = _orders
        .where(
          (o) =>
              o.status == OrderStatus.created || o.status == OrderStatus.paid,
        )
        .toList();
    final inProgress = _orders
        .where((o) => o.status == OrderStatus.inProgress)
        .toList();
    final delivered = _orders
        .where((o) => o.status == OrderStatus.delivered)
        .toList();
    final history = _orders
        .where(
          (o) =>
              o.status == OrderStatus.completed ||
              o.status == OrderStatus.cancelled ||
              o.status == OrderStatus.disputed,
        )
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('接單管理')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _orders.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text('暫時未有訂單', style: TextStyle(color: Colors.grey[600])),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  if (pending.isNotEmpty) ...[
                    _SectionHeader(title: '待處理 (${pending.length})'),
                    ...pending.map((o) => _OrderCard(order: o)),
                  ],
                  if (inProgress.isNotEmpty) ...[
                    _SectionHeader(title: '進行中 (${inProgress.length})'),
                    ...inProgress.map((o) => _OrderCard(order: o)),
                  ],
                  if (delivered.isNotEmpty) ...[
                    _SectionHeader(title: '待驗收 (${delivered.length})'),
                    ...delivered.map((o) => _OrderCard(order: o)),
                  ],
                  if (history.isNotEmpty) ...[
                    _SectionHeader(title: '歷史訂單 (${history.length})'),
                    ...history.map((o) => _OrderCard(order: o)),
                  ],
                ],
              ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.grey[600],
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => context.push('/orders/${order.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.listingTitle ?? '訂單',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '買家：${order.guestDisplayName ?? '未命名買家'}',
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  OrderStatusBadge(
                    status: order.status,
                    labelOverride:
                        order.status == OrderStatus.created &&
                            order.settlementStrategySnapshot ==
                                SettlementStrategy.externalSeller
                        ? '待聯絡買家'
                        : null,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    order.priceDisplay,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
