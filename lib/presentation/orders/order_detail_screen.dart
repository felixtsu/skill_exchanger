import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/providers.dart';
import '../../data/models/order.dart';
import '../../data/models/order_message.dart';
import '../../data/models/review.dart';
import '../../data/models/seller_program.dart';
import '../../widgets/order_status_badge.dart';
import '../../widgets/rating_stars.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  Order? _order;
  List<Review> _reviews = [];
  List<OrderMessage> _messages = [];
  final _messageController = TextEditingController();
  bool _loading = true;
  bool _actionLoading = false;
  bool _sendingMessage = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final orderRepo = ref.read(orderRepositoryProvider);
      final reviewRepo = ref.read(reviewRepositoryProvider);
      final messageRepo = ref.read(orderMessageRepositoryProvider);
      final order = await orderRepo.getOrder(widget.orderId);
      final reviews = order == null
          ? <Review>[]
          : await reviewRepo.getReviewsForOrder(widget.orderId);
      final messages = order == null
          ? <OrderMessage>[]
          : await messageRepo.getMessages(widget.orderId);
      if (mounted) {
        setState(() {
          _order = order;
          _reviews = reviews;
          _messages = messages;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    final profile = ref.read(authNotifierProvider);
    final body = _messageController.text.trim();
    if (profile == null || body.isEmpty || _sendingMessage) return;

    setState(() => _sendingMessage = true);
    try {
      final message = await ref
          .read(orderMessageRepositoryProvider)
          .sendMessage(
            orderId: widget.orderId,
            senderId: profile.id,
            body: body,
          );
      if (mounted) {
        setState(() {
          _messages = [..._messages, message];
          _messageController.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('訊息發送失敗：$e')));
      }
    } finally {
      if (mounted) setState(() => _sendingMessage = false);
    }
  }

  Future<void> _pay() async {
    setState(() => _actionLoading = true);
    try {
      final checkoutUrl = await ref
          .read(orderRepositoryProvider)
          .createCheckoutSession(widget.orderId);
      final launched = await launchUrl(
        Uri.parse(checkoutUrl),
        webOnlyWindowName: '_self',
      );
      if (!launched) {
        throw Exception('未能開啟付款頁面');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('付款失敗：$e')));
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _start() => _doAction(
    () => ref.read(orderRepositoryProvider).startOrder(widget.orderId),
  );
  Future<void> _cancel() => _doAction(
    () => ref.read(orderRepositoryProvider).cancelOrder(widget.orderId),
  );
  Future<void> _complete() => _doAction(
    () => ref.read(orderRepositoryProvider).completeOrder(widget.orderId),
  );

  Future<void> _doAction(Future<Order> Function() fn) async {
    setState(() => _actionLoading = true);
    try {
      final updated = await fn();
      if (mounted) setState(() => _order = updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('操作失敗：$e')));
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<void> _deliver() async {
    final noteController = TextEditingController();
    final urlController = TextEditingController(
      text: 'https://deliverables.demo/file.pdf',
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('提交交付件'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlController,
              decoration: const InputDecoration(
                labelText: '交付件 URL',
                hintText: 'https://storage.supabase.co/...',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(labelText: '備註（可選）'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('提交'),
          ),
        ],
      ),
    );

    if (result == true) {
      await _doAction(
        () => ref
            .read(orderRepositoryProvider)
            .deliverOrder(
              widget.orderId,
              urlController.text,
              noteController.text.isEmpty ? null : noteController.text,
            ),
      );
    }
  }

  Future<void> _leaveReview(int rating, String comment) async {
    final profile = ref.read(authNotifierProvider);
    if (profile == null || _order == null) return;
    if (profile.id != _order!.guestId ||
        _order!.status != OrderStatus.completed) {
      return;
    }

    try {
      final reviewRepo = ref.read(reviewRepositoryProvider);

      await reviewRepo.createReview(
        orderId: widget.orderId,
        reviewerId: profile.id,
        revieweeId: _order!.hostId,
        rating: rating,
        comment: comment,
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('評價已發佈')));
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('評價失敗：$e')));
      }
    }
  }

  void _showReviewDialog() {
    int selectedRating = 5;
    final commentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('留下評價'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => IconButton(
                    icon: Icon(
                      i < selectedRating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 32,
                    ),
                    onPressed: () =>
                        setDialogState(() => selectedRating = i + 1),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: commentCtrl,
                decoration: const InputDecoration(
                  labelText: '評價內容',
                  hintText: '講下你的體驗...',
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _leaveReview(selectedRating, commentCtrl.text);
              },
              child: const Text('發佈'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_order == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            _loadError == null ? '訂單不存在' : '載入訂單失敗\n$_loadError',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final order = _order!;
    final profile = ref.watch(authNotifierProvider);
    final isGuest = profile?.id == order.guestId;
    final isHost = profile?.id == order.hostId;
    final hasReviewed =
        profile != null &&
        _reviews.any((review) => review.reviewerId == profile.id);
    final canReview =
        isGuest && order.status == OrderStatus.completed && !hasReviewed;

    return Scaffold(
      appBar: AppBar(title: const Text('訂單詳情')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    OrderStatusBadge(
                      status: order.status,
                      large: true,
                      labelOverride:
                          order.status == OrderStatus.created &&
                              order.settlementStrategySnapshot ==
                                  SettlementStrategy.externalSeller
                          ? '待服務方聯絡'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    _StatusTimeline(order: order),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Order info
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.listingTitle ?? '服務訂單',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(label: '訂單編號', value: order.id.substring(0, 8)),
                    _InfoRow(
                      label: '買家',
                      value: order.guestDisplayName ?? '未命名買家',
                    ),
                    _InfoRow(
                      label: '服務方',
                      value: order.hostDisplayName ?? '未命名服務方',
                    ),
                    const Divider(height: 24),
                    _InfoRow(label: '訂單金額', value: order.priceDisplay),
                    if (isHost) ...[
                      _InfoRow(label: '平台費', value: order.platformFeeDisplay),
                      _InfoRow(
                        label: '服務方收益',
                        value: order.hostPayoutDisplay,
                        highlight: true,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Private order conversation
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '訂單溝通',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '只有此訂單的買家和服務方可以查看。可在這裡確認需求、聯絡方式及外部付款安排。',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 12),
                    if (_messages.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          isGuest
                              ? '請先告訴服務方你的需求或方便聯絡的方式。'
                              : '買家尚未留言，你也可以主動說明下一步安排。',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      )
                    else
                      ..._messages.map(
                        (message) => _OrderMessageBubble(
                          message: message,
                          isMine: message.senderId == profile?.id,
                        ),
                      ),
                    if (order.status != OrderStatus.cancelled) ...[
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _messageController,
                              minLines: 1,
                              maxLines: 4,
                              maxLength: 2000,
                              decoration: const InputDecoration(
                                labelText: '輸入訊息',
                                hintText: '需求、聯絡方法、付款或交付安排…',
                                counterText: '',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: _sendingMessage ? null : _sendMessage,
                            icon: _sendingMessage
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Deliverable
            if (order.deliverableUrl != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '交付件',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        order.deliverableUrl!,
                        style: const TextStyle(
                          color: Colors.blue,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      if (order.deliverableNote != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          order.deliverableNote!,
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Reviews
            if (_reviews.isNotEmpty) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '評價',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._reviews.map(
                        (r) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    r.reviewerDisplayName ?? '匿名用戶',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  RatingStars(rating: r.rating),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                r.comment,
                                style: TextStyle(color: Colors.grey[700]),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _ActionButtons(
            order: order,
            isGuest: isGuest,
            isHost: isHost,
            loading: _actionLoading,
            onPay: _pay,
            onStart: _start,
            onDeliver: _deliver,
            onComplete: _complete,
            onCancel: _cancel,
            canReview: canReview,
            onReview: _showReviewDialog,
          ),
        ),
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  final Order order;
  const _StatusTimeline({required this.order});

  @override
  Widget build(BuildContext context) {
    final isExternal =
        order.settlementStrategySnapshot == SettlementStrategy.externalSeller;
    final steps = isExternal
        ? <(String, String, DateTime?)>[
            ('created', '已提交請求', order.createdAt),
            ('inProgress', '進行中', null),
            ('delivered', '已交付', order.deliveredAt),
            ('completed', '已完成', order.completedAt),
          ]
        : <(String, String, DateTime?)>[
            ('created', '落單', order.createdAt),
            ('paid', '已付款', order.paidAt),
            ('inProgress', '進行中', null),
            ('delivered', '已交付', order.deliveredAt),
            ('completed', '已完成', order.completedAt),
          ];

    final currentIdx = isExternal
        ? switch (order.status) {
            OrderStatus.created => 0,
            OrderStatus.inProgress => 1,
            OrderStatus.delivered => 2,
            OrderStatus.completed => 3,
            _ => 0,
          }
        : switch (order.status) {
            OrderStatus.created => 0,
            OrderStatus.paid => 1,
            OrderStatus.inProgress => 2,
            OrderStatus.delivered => 3,
            OrderStatus.completed => 4,
            _ => 0,
          };

    return Row(
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          // Connector
          final idx = i ~/ 2;
          final active = idx < currentIdx;
          return Container(
            width: 20,
            height: 2,
            color: active ? Colors.blue : Colors.grey[300],
          );
        } else {
          // Step
          final idx = i ~/ 2;
          final active = idx <= currentIdx;
          return Column(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? Colors.blue : Colors.grey[300],
                ),
              ),
            ],
          );
        }
      }),
    );
  }
}

class _OrderMessageBubble extends StatelessWidget {
  final OrderMessage message;
  final bool isMine;

  const _OrderMessageBubble({required this.message, required this.isMine});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 520),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isMine
              ? Theme.of(context).colorScheme.primaryContainer
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.senderDisplayName ?? (isMine ? '你' : '訂單參與者'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 3),
            Text(message.body),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _InfoRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(
            value,
            style: TextStyle(
              fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
              color: highlight ? Theme.of(context).colorScheme.primary : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final Order order;
  final bool isGuest;
  final bool isHost;
  final bool loading;
  final VoidCallback onPay;
  final VoidCallback onStart;
  final VoidCallback onDeliver;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final bool canReview;
  final VoidCallback onReview;

  const _ActionButtons({
    required this.order,
    required this.isGuest,
    required this.isHost,
    required this.loading,
    required this.onPay,
    required this.onStart,
    required this.onDeliver,
    required this.onComplete,
    required this.onCancel,
    required this.canReview,
    required this.onReview,
  });

  @override
  Widget build(BuildContext context) {
    if (order.status == OrderStatus.completed ||
        order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.disputed) {
      return canReview
          ? OutlinedButton(
              onPressed: onReview,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('評價此訂單的服務方'),
            )
          : const SizedBox.shrink();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isGuest && order.status == OrderStatus.created)
          if (order.settlementStrategySnapshot ==
              SettlementStrategy.externalSeller)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.contact_support_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '此服務由 ${order.hostDisplayName ?? '服務方'} 直接收款。'
                        '你的服務請求已建立，服務方會聯絡你安排付款；平台不會收取這筆款項。',
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : onPay,
                child: loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text('立即付款 ${order.priceDisplay}'),
              ),
            ),
        if (isHost &&
            (order.status == OrderStatus.paid ||
                (order.status == OrderStatus.created &&
                    order.settlementStrategySnapshot ==
                        SettlementStrategy.externalSeller)))
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: loading ? null : onStart,
              child: loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      order.status == OrderStatus.created
                          ? '確認接單並開始服務'
                          : '接單開始',
                    ),
            ),
          ),
        if (isHost && order.status == OrderStatus.inProgress)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: loading ? null : onDeliver,
              child: loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('提交交付件'),
            ),
          ),
        if (isGuest && order.status == OrderStatus.delivered)
          Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: loading ? null : onComplete,
                  child: loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('確認驗收'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: loading ? null : onCancel,
                  child: const Text('取消訂單'),
                ),
              ),
            ],
          ),
        if ((isGuest || isHost) && order.status == OrderStatus.created)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: loading ? null : onCancel,
                child: const Text('取消訂單'),
              ),
            ),
          ),
      ],
    );
  }
}
