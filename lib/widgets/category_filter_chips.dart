import 'package:flutter/material.dart';
import '../data/models/listing.dart';

class CategoryFilterChips extends StatelessWidget {
  final ListingCategory category;
  final bool selected;
  final VoidCallback onSelected;

  const CategoryFilterChips({
    super.key,
    required this.category,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(_catLabel(category)),
      selected: selected,
      onSelected: (_) => onSelected(),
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
}
