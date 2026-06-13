import 'package:flutter/material.dart';
import '../data/models/listing.dart';

class ListingCard extends StatelessWidget {
  final Listing listing;
  final VoidCallback? onTap;

  const ListingCard({super.key, required this.listing, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                listing.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: Colors.grey.shade200,
                              child: Text(
                                (listing.hostDisplayName ?? 'H')[0],
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              listing.hostDisplayName ?? '未命名服務方',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[600],
                              ),
                            ),
                            if (listing.hostIsVerified == true) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.verified,
                                size: 14,
                                color: Colors.blue,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Category + Format chips
              Row(
                children: [
                  Chip(
                    label: Text(_catLabel(listing.category)),
                    backgroundColor: Colors.blue.shade50,
                    visualDensity: VisualDensity.compact,
                    labelStyle: const TextStyle(fontSize: 11),
                    padding: EdgeInsets.zero,
                  ),
                  const SizedBox(width: 6),
                  Chip(
                    label: Text(_fmtLabel(listing.format)),
                    backgroundColor: Colors.grey.shade100,
                    visualDensity: VisualDensity.compact,
                    labelStyle: const TextStyle(fontSize: 11),
                    padding: EdgeInsets.zero,
                  ),
                  if (listing.isLayerA) ...[
                    const SizedBox(width: 6),
                    Chip(
                      avatar: const Icon(
                        Icons.verified,
                        size: 12,
                        color: Colors.blue,
                      ),
                      label: const Text('專業認證'),
                      backgroundColor: const Color(0xFFE0F2FE),
                      visualDensity: VisualDensity.compact,
                      labelStyle: const TextStyle(fontSize: 11),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        listing.priceDisplay,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      Text(
                        '${listing.deliveryDays}日 · ${listing.revisions}次修改',
                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _catLabel(ListingCategory cat) {
    const labels = {
      ListingCategory.legal: '法律',
      ListingCategory.architecture: '建築',
      ListingCategory.accounting: '會計',
      ListingCategory.engineering: '工程',
      ListingCategory.coding: '編程',
      ListingCategory.design: '設計',
      ListingCategory.writing: '寫作',
      ListingCategory.video: '影片',
      ListingCategory.language: '語言',
      ListingCategory.other: '其他',
    };
    return labels[cat] ?? cat.name;
  }

  String _fmtLabel(ListingFormat fmt) {
    switch (fmt) {
      case ListingFormat.online:
        return '網上';
      case ListingFormat.inPerson:
        return '面對面';
      case ListingFormat.deliverable:
        return '交付件';
    }
  }
}
