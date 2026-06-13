import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../data/models/payout.dart';

class PayoutsScreen extends ConsumerStatefulWidget {
  const PayoutsScreen({super.key});

  @override
  ConsumerState<PayoutsScreen> createState() => _PayoutsScreenState();
}

class _PayoutsScreenState extends ConsumerState<PayoutsScreen> {
  List<Payout> _payouts = [];
  int _totalReleased = 0;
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
      final repo = ref.read(payoutRepositoryProvider);
      final payouts = await repo.getMyPayouts(profile.id);
      final total = await repo.getTotalReleased(profile.id);
      if (mounted) {
        setState(() {
          _payouts = payouts;
          _totalReleased = total;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('我的收益')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                slivers: [
                  // Summary card
                  SliverToBoxAdapter(
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(context).colorScheme.primary,
                            Theme.of(
                              context,
                            ).colorScheme.primary.withValues(alpha: 0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '累計已到帳',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'HK\$${(_totalReleased / 100).toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_payouts.where((p) => p.status == PayoutStatus.released).length} 筆已到帳 · '
                            '${_payouts.where((p) => p.status == PayoutStatus.pending).length} 筆待放款',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // List header
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Text(
                        '收益明細',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                  if (_payouts.isEmpty)
                    SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '暫時未有收益紀錄',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final payout = _payouts[index];
                        return _PayoutTile(payout: payout);
                      }, childCount: _payouts.length),
                    ),
                ],
              ),
            ),
    );
  }
}

class _PayoutTile extends StatelessWidget {
  final Payout payout;
  const _PayoutTile({required this.payout});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: payout.status == PayoutStatus.released
              ? Colors.green.shade50
              : Colors.orange.shade50,
          child: Icon(
            payout.status == PayoutStatus.released
                ? Icons.check_circle
                : Icons.schedule,
            color: payout.status == PayoutStatus.released
                ? Colors.green
                : Colors.orange,
          ),
        ),
        title: Text(
          payout.listingTitle ?? '訂單 ${payout.orderId.substring(0, 8)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          payout.status == PayoutStatus.released && payout.releasedAt != null
              ? '已到帳 ${_fmtDate(payout.releasedAt!)}'
              : '待放款 · 平台佣金 ${payout.platformFeeDisplay}',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '+${payout.amountDisplay}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: payout.status == PayoutStatus.released
                    ? Colors.green
                    : Colors.grey,
              ),
            ),
            Text(
              payout.statusLabel,
              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  String _fmtDate(DateTime dt) {
    return '${dt.month}/${dt.day}/${dt.year}';
  }
}
