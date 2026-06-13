import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../data/models/listing.dart';
import '../../data/models/review.dart';
import '../../widgets/rating_stars.dart';

class ListingDetailScreen extends ConsumerStatefulWidget {
  final String listingId;

  const ListingDetailScreen({super.key, required this.listingId});

  @override
  ConsumerState<ListingDetailScreen> createState() =>
      _ListingDetailScreenState();
}

class _ListingDetailScreenState extends ConsumerState<ListingDetailScreen> {
  Listing? _listing;
  List<Review> _reviews = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final listingRepo = ref.read(listingRepositoryProvider);
    final reviewRepo = ref.read(reviewRepositoryProvider);

    final listing = await listingRepo.getListing(widget.listingId);
    final reviews = await reviewRepo.getReviewsForListing(widget.listingId);

    if (mounted) {
      setState(() {
        _listing = listing;
        _reviews = reviews;
        _loading = false;
      });
    }
  }

  Future<void> _order() async {
    if (_listing == null) return;
    final profile = ref.read(authNotifierProvider);
    if (profile == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('請先登入')));
      return;
    }

    try {
      final orderRepo = ref.read(orderRepositoryProvider);
      await orderRepo.createOrder(_listing!, profile.id);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('訂單已建立')));
        context.go('/orders');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('落單失敗：$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_listing == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('服務不存在')),
      );
    }

    final listing = _listing!;
    final avgRating = _reviews.isEmpty
        ? 0.0
        : _reviews.map((r) => r.rating).reduce((a, b) => a + b) /
              _reviews.length;

    return Scaffold(
      appBar: AppBar(title: const Text('服務詳情')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category + Layer badge
            Row(
              children: [
                Chip(
                  label: Text(_categoryLabel(listing.category)),
                  backgroundColor: Colors.blue.shade50,
                ),
                const SizedBox(width: 8),
                Chip(
                  label: Text(_formatLabel(listing.format)),
                  backgroundColor: Colors.grey.shade100,
                ),
                if (listing.isLayerA) ...[
                  const SizedBox(width: 8),
                  const Chip(
                    avatar: Icon(Icons.verified, size: 16, color: Colors.blue),
                    label: Text('專業認證'),
                    backgroundColor: Color(0xFFE0F2FE),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // Title
            Text(
              listing.title,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            // Host info
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.grey.shade200,
                  child: Text(
                    (listing.hostDisplayName ?? 'H')[0],
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            listing.hostDisplayName ?? '未命名服務方',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (listing.hostIsVerified == true) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.verified,
                              size: 16,
                              color: Colors.blue,
                            ),
                          ],
                        ],
                      ),
                      if (listing.isLayerA && listing.hostIsVerified == true)
                        Text(
                          listing.hostLicenseNo ?? '',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Stats
            Row(
              children: [
                _StatChip(
                  icon: Icons.star,
                  label: avgRating > 0 ? avgRating.toStringAsFixed(1) : '暫無',
                  color: Colors.amber,
                ),
                const SizedBox(width: 16),
                _StatChip(
                  icon: Icons.reviews_outlined,
                  label: '${_reviews.length} 個評價',
                  color: Colors.grey,
                ),
                const SizedBox(width: 16),
                _StatChip(
                  icon: Icons.schedule,
                  label: '${listing.deliveryDays} 日交付',
                  color: Colors.green,
                ),
                const SizedBox(width: 16),
                _StatChip(
                  icon: Icons.repeat,
                  label: '${listing.revisions} 次修改',
                  color: Colors.purple,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Price
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    listing.priceDisplay,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '平台佣金 10%',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      Text(
                        '服務方實收 ${_hostPayout(listing.priceCents)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Description
            Text(
              '服務內容',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              listing.description,
              style: TextStyle(height: 1.6, color: Colors.grey[700]),
            ),
            const SizedBox(height: 24),

            // Reviews
            if (_reviews.isNotEmpty) ...[
              Text(
                '評價 (${_reviews.length})',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ..._reviews.map(
                (r) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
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
              ),
            ],
            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: _order,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: Text('立即落單 — ${listing.priceDisplay}'),
          ),
        ),
      ),
    );
  }

  String _categoryLabel(ListingCategory cat) {
    const labels = {
      ListingCategory.legal: '法律服務',
      ListingCategory.architecture: '建築設計',
      ListingCategory.accounting: '會計稅務',
      ListingCategory.engineering: '工程服務',
      ListingCategory.coding: '編程教學',
      ListingCategory.design: '設計服務',
      ListingCategory.writing: '寫作／文案',
      ListingCategory.video: '影片製作',
      ListingCategory.language: '語言教學',
      ListingCategory.other: '其他服務',
    };
    return labels[cat] ?? cat.name;
  }

  String _formatLabel(ListingFormat fmt) {
    switch (fmt) {
      case ListingFormat.online:
        return '網上';
      case ListingFormat.inPerson:
        return '面對面';
      case ListingFormat.deliverable:
        return '交付件';
    }
  }

  String _hostPayout(int cents) {
    return 'HK\$${((cents * 0.90) / 100).toStringAsFixed(0)}';
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[700])),
      ],
    );
  }
}
