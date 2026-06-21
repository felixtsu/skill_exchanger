import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/providers.dart';
import '../../data/models/payout.dart';
import '../../data/models/profile.dart';
import '../../data/models/seller_program.dart';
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
    if (profile == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    setState(() => _loading = true);
    if (profile.settlementStrategy != SettlementStrategy.platformTransfer) {
      if (mounted) {
        setState(() {
          _payouts = [];
          _summary = const PayoutSummary(
            availableCents: 0,
            paidOutCents: 0,
            heldCents: 0,
            pendingCount: 0,
          );
          _loading = false;
        });
      }
      return;
    }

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
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setupStripeConnect() async {
    setState(() => _actionLoading = true);
    try {
      final result = await ref
          .read(payoutRepositoryProvider)
          .setupStripeConnect();
      if (result.url != null) {
        await launchUrl(
          Uri.parse(result.url!),
          mode: LaunchMode.externalApplication,
        );
      } else if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Stripe 收款設定已完成')));
      }
      await ref.read(authNotifierProvider.notifier).refresh();
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Stripe 設定失敗：$e')));
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _withdrawToStripe() async {
    setState(() => _actionLoading = true);
    try {
      final result = await ref
          .read(payoutRepositoryProvider)
          .requestWithdrawal();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '已提交 ${result.payoutCount} 筆提現：HK\$${(result.amountCents / 100).toStringAsFixed(0)}',
            ),
          ),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('提現失敗，請先完成 Stripe 收款設定：$e')));
      }
      final profile = ref.read(authNotifierProvider);
      if (!(profile?.stripePayoutsEnabled ?? false)) {
        await _setupStripeConnect();
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _openStripeDashboard() async {
    setState(() => _actionLoading = true);
    try {
      final url = await ref
          .read(payoutRepositoryProvider)
          .createStripeDashboardLink();
      final launched = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!launched) throw Exception('未能開啟 Stripe Dashboard');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Stripe Dashboard：$e')));
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authNotifierProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Seller 收款')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : profile == null
          ? const Center(child: Text('請先登入'))
          : RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _SellerProgramCard(
                      profile: profile,
                      actionLoading: _actionLoading,
                      onSetupConnect: _setupStripeConnect,
                      onOpenDashboard: _openStripeDashboard,
                    ),
                  ),
                  if (profile.settlementStrategy ==
                      SettlementStrategy.platformTransfer) ...[
                    SliverToBoxAdapter(
                      child: _PlatformTransferSummary(
                        profile: profile,
                        summary: _summary,
                        actionLoading: _actionLoading,
                        onSetupConnect: _setupStripeConnect,
                        onWithdraw: _withdrawToStripe,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: Text(
                          '收益明細',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    if (_payouts.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: _EmptyPayouts(),
                      )
                    else
                      SliverList(
                        delegate: SliverChildBuilderDelegate((context, index) {
                          return _PayoutTile(payout: _payouts[index]);
                        }, childCount: _payouts.length),
                      ),
                  ] else
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _SettlementExplanation(profile: profile),
                    ),
                ],
              ),
            ),
    );
  }
}

class _SellerProgramCard extends StatelessWidget {
  final Profile profile;
  final bool actionLoading;
  final VoidCallback onSetupConnect;
  final VoidCallback onOpenDashboard;

  const _SellerProgramCard({
    required this.profile,
    required this.actionLoading,
    required this.onSetupConnect,
    required this.onOpenDashboard,
  });

  @override
  Widget build(BuildContext context) {
    final program = profile.sellerProgram;
    final feePercent = profile.applicationFeeBps / 100;
    final canManageConnect = program != SellerProgram.directory;

    final (icon, title, subtitle) = switch (program) {
      SellerProgram.directory => (
        Icons.list_alt,
        'Stage 1 · Directory',
        'Seller 直接收款；平台以 listing fee 建立最早收入。',
      ),
      SellerProgram.inviteConnect => (
        Icons.group_add_outlined,
        'Stage 2 · Invite Connect',
        '平台審批受邀 seller；獲邀後由 seller 完成 Stripe hosted onboarding。',
      ),
      SellerProgram.selfServeConnect => (
        Icons.rocket_launch_outlined,
        'Stage 3 · Self-serve Connect',
        'Seller 自助完成 onboarding，平台按 capability 開放收款。',
      ),
    };

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(subtitle),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(label: Text(profile.settlementStrategy.label)),
              if (profile.applicationFeeBps > 0)
                Chip(label: Text('平台費 ${feePercent.toStringAsFixed(0)}%')),
              if (program != SellerProgram.directory)
                Chip(
                  label: Text(
                    profile.stripePayoutsEnabled
                        ? 'Connect ready'
                        : 'Connect not ready',
                  ),
                ),
            ],
          ),
          if (program == SellerProgram.inviteConnect &&
              profile.stripeAccountId == null) ...[
            const SizedBox(height: 12),
            const Text('你的 seller 帳戶已獲平台邀請，可以開始 Stripe onboarding。'),
          ],
          if (canManageConnect) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: actionLoading ? null : onSetupConnect,
                  icon: const Icon(Icons.account_balance),
                  label: Text(
                    profile.stripePayoutsEnabled
                        ? '更新 Stripe 設定'
                        : '開始 Stripe onboarding',
                  ),
                ),
                if (profile.stripeAccountId != null)
                  OutlinedButton.icon(
                    onPressed: actionLoading ? null : onOpenDashboard,
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('開啟 Stripe Dashboard'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SettlementExplanation extends StatelessWidget {
  final Profile profile;

  const _SettlementExplanation({required this.profile});

  @override
  Widget build(BuildContext context) {
    final directory =
        profile.settlementStrategy == SettlementStrategy.externalSeller;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              directory
                  ? Icons.receipt_long_outlined
                  : Icons.call_split_outlined,
              size: 52,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              directory ? '沒有平台提款餘額' : '收益直接進入 connected account',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              directory
                  ? 'Buyer 由 seller 直接收款；平台只管理 listing 服務。'
                  : 'Checkout 已按 destination charge 分賬，不會再生成平台 withdrawal ledger。',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _PlatformTransferSummary extends StatelessWidget {
  final Profile profile;
  final PayoutSummary summary;
  final bool actionLoading;
  final VoidCallback onSetupConnect;
  final VoidCallback onWithdraw;

  const _PlatformTransferSummary({
    required this.profile,
    required this.summary,
    required this.actionLoading,
    required this.onSetupConnect,
    required this.onWithdraw,
  });

  @override
  Widget build(BuildContext context) {
    final stripeReady = profile.stripePayoutsEnabled;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('可提現收入', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          Text(
            'HK\$${(summary.availableCents / 100).toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '已轉出 HK\$${(summary.paidOutCents / 100).toStringAsFixed(0)} · '
            '${summary.pendingCount} 筆完成訂單可提現',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: actionLoading ? null : onSetupConnect,
                icon: const Icon(Icons.account_balance),
                label: Text(stripeReady ? '更新 Stripe 設定' : '設定 Stripe 收款'),
              ),
              FilledButton.tonalIcon(
                onPressed:
                    actionLoading || summary.availableCents <= 0 || !stripeReady
                    ? null
                    : onWithdraw,
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Transfer 到 Stripe'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyPayouts extends StatelessWidget {
  const _EmptyPayouts();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 56,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 12),
          Text('暫時未有收益紀錄', style: TextStyle(color: Colors.grey[600])),
        ],
      ),
    );
  }
}

class _PayoutTile extends StatelessWidget {
  final Payout payout;

  const _PayoutTile({required this.payout});

  @override
  Widget build(BuildContext context) {
    final released = payout.status == PayoutStatus.released;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: released
              ? Colors.green.shade50
              : Colors.orange.shade50,
          child: Icon(
            released ? Icons.check_circle : Icons.schedule,
            color: released ? Colors.green : Colors.orange,
          ),
        ),
        title: Text(
          payout.listingTitle ?? '訂單 ${payout.orderId.substring(0, 8)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          released && payout.releasedAt != null
              ? '已轉到 connected account · ${_fmtDate(payout.releasedAt!)}'
              : '可提現 · 平台費 ${payout.platformFeeDisplay}',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '+${payout.amountDisplay}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: released ? Colors.green : Colors.grey,
              ),
            ),
            Text(
              released ? '已轉出' : '可提現',
              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  String _fmtDate(DateTime dt) => '${dt.year}/${dt.month}/${dt.day}';
}
