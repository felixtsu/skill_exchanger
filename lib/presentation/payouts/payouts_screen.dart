import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/providers.dart';
import '../../data/models/payout.dart';
import '../../data/repositories/payout_repository.dart';

class PayoutsScreen extends ConsumerStatefulWidget {
  const PayoutsScreen({super.key});

  @override
  ConsumerState<PayoutsScreen> createState() => _PayoutsScreenState();
}

class _PayoutsScreenState extends ConsumerState<PayoutsScreen> {
  List<Payout> _payouts = [];
  PayoutSummary _summary = const PayoutSummary(
    availableCents: 0,
    paidOutCents: 0,
    heldCents: 0,
    pendingCount: 0,
  );
  bool _loading = true;
  bool _actionLoading = false;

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
      final summary = await repo.getSummary(profile.id);
      if (mounted) {
        setState(() {
          _payouts = payouts;
          _summary = summary;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setupStripeConnect() async {
    setState(() => _actionLoading = true);
    try {
      final repo = ref.read(payoutRepositoryProvider);
      final result = await repo.setupStripeConnect();
      if (result.url != null) {
        await launchUrl(
          Uri.parse(result.url!),
          mode: LaunchMode.externalApplication,
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stripe 收款設定已完成')),
        );
      }
      await ref.read(authNotifierProvider.notifier).refresh();
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Stripe 設定失敗：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _withdrawToStripe() async {
    setState(() => _actionLoading = true);
    try {
      final repo = ref.read(payoutRepositoryProvider);
      final result = await repo.requestWithdrawal();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '已提交 ${result.payoutCount} 筆提现：HK\$${(result.amountCents / 100).toStringAsFixed(0)}',
            ),
          ),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('提现失敗，請先完成 Stripe 收款設定：$e')),
        );
      }
      final profile = ref.read(authNotifierProvider);
      if (!(profile?.stripePayoutsEnabled ?? false)) {
        await _setupStripeConnect();
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authNotifierProvider);
    final stripeReady = profile?.stripePayoutsEnabled ?? false;
    final availableCents = _summary.availableCents;

    return Scaffold(
      appBar: AppBar(title: const Text('我的收益')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                slivers: [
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
                            '可提现收入',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'HK\$${(availableCents / 100).toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '已提现 HK\$${(_summary.paidOutCents / 100).toStringAsFixed(0)} · '
                            '${_summary.pendingCount} 筆完成訂單可提现',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: _actionLoading
                                    ? null
                                    : _setupStripeConnect,
                                icon: const Icon(Icons.account_balance),
                                label: Text(
                                  stripeReady ? '更新 Stripe 設定' : '設定 Stripe 收款',
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _actionLoading ||
                                        availableCents <= 0 ||
                                        !stripeReady
                                    ? null
                                    : _withdrawToStripe,
                                icon: const Icon(Icons.payments_outlined),
                                label: const Text('提现到 Stripe'),
                              ),
                            ],
                          ),
                          if (!stripeReady) ...[
                            const SizedBox(height: 10),
                            const Text(
                              '首次提现前需要完成 Stripe Connect onboarding。',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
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
              ? '已提现 ${_fmtDate(payout.releasedAt!)}'
              : '可提现 · 平台佣金 ${payout.platformFeeDisplay}',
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
