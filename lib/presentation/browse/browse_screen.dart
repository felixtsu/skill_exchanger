import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../data/models/listing.dart';
import '../../widgets/listing_card.dart';
import '../../widgets/category_filter_chips.dart';

class BrowseScreen extends ConsumerStatefulWidget {
  const BrowseScreen({super.key});

  @override
  ConsumerState<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends ConsumerState<BrowseScreen> {
  final _searchController = TextEditingController();
  ListingCategory? _selectedCategory;
  bool _layerAOnly = false;
  int? _minPrice;
  int? _maxPrice;
  List<Listing> _listings = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadListings();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadListings() async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(listingRepositoryProvider);
      final results = await repo.listListings(
        category: _selectedCategory,
        query: _searchController.text,
        minPriceCents: _minPrice != null ? _minPrice! * 100 : null,
        maxPriceCents: _maxPrice != null ? _maxPrice! * 100 : null,
        layerAOnly: _layerAOnly ? true : null,
      );
      if (mounted) setState(() => _listings = results);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('專業服務市集'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: '搜尋服務...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _loadListings();
                        },
                      )
                    : null,
              ),
              onSubmitted: (_) => _loadListings(),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                FilterChip(
                  label: const Text('全部'),
                  selected: !_layerAOnly && _selectedCategory == null,
                  onSelected: (_) {
                    setState(() {
                      _layerAOnly = false;
                      _selectedCategory = null;
                    });
                    _loadListings();
                  },
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified, size: 14, color: Colors.blue),
                      SizedBox(width: 4),
                      Text('專業認證'),
                    ],
                  ),
                  selected: _layerAOnly,
                  onSelected: (_) {
                    setState(() {
                      _layerAOnly = !_layerAOnly;
                      _selectedCategory = null;
                    });
                    _loadListings();
                  },
                ),
                const SizedBox(width: 8),
                ...ListingCategory.values.map(
                  (cat) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: CategoryFilterChips(
                      category: cat,
                      selected: _selectedCategory == cat,
                      onSelected: () {
                        setState(() {
                          _selectedCategory = _selectedCategory == cat
                              ? null
                              : cat;
                          _layerAOnly = false;
                        });
                        _loadListings();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _listings.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '暫時未有符合條件的服務',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadListings,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _listings.length,
                      itemBuilder: (context, index) {
                        final listing = _listings[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ListingCard(
                            listing: listing,
                            onTap: () => context.push('/listing/${listing.id}'),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) => _FilterSheet(
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        layerAOnly: _layerAOnly,
        onApply: (min, max, layerA) {
          setState(() {
            _minPrice = min;
            _maxPrice = max;
            _layerAOnly = layerA;
          });
          Navigator.pop(context);
          _loadListings();
        },
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  final int? minPrice;
  final int? maxPrice;
  final bool layerAOnly;
  final void Function(int?, int?, bool) onApply;

  const _FilterSheet({
    this.minPrice,
    this.maxPrice,
    required this.layerAOnly,
    required this.onApply,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late int? _min;
  late int? _max;
  late bool _layerA;

  @override
  void initState() {
    super.initState();
    _min = widget.minPrice;
    _max = widget.maxPrice;
    _layerA = widget.layerAOnly;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('篩選', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Text('價格範圍 (HK\$)', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '最低',
                    hintText: '100',
                  ),
                  onChanged: (v) => _min = int.tryParse(v),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('—'),
              ),
              Expanded(
                child: TextField(
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '最高',
                    hintText: '20000',
                  ),
                  onChanged: (v) => _max = int.tryParse(v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: const Text('只顯示專業認證'),
            subtitle: const Text('Layer A（律師／建築師／會計師／工程師）'),
            value: _layerA,
            onChanged: (v) => setState(() => _layerA = v),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => widget.onApply(_min, _max, _layerA),
              child: const Text('套用篩選'),
            ),
          ),
        ],
      ),
    );
  }
}
