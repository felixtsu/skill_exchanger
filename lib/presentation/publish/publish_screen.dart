import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../data/models/listing.dart';

class PublishScreen extends ConsumerStatefulWidget {
  const PublishScreen({super.key});

  @override
  ConsumerState<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends ConsumerState<PublishScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _daysCtrl = TextEditingController();
  final _revisionsCtrl = TextEditingController(text: '1');
  ListingCategory _category = ListingCategory.other;
  ListingFormat _format = ListingFormat.online;
  bool _loading = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _daysCtrl.dispose();
    _revisionsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final profile = ref.read(authNotifierProvider);
    if (profile == null) return;
    if (!profile.isHost) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('買家帳戶不能刊登服務')));
      return;
    }

    setState(() => _loading = true);
    try {
      final repo = ref.read(listingRepositoryProvider);
      await repo.createListing(
        hostId: profile.id,
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        category: _category,
        format: _format,
        priceCents: (int.parse(_priceCtrl.text) * 100).round(),
        deliveryDays: int.parse(_daysCtrl.text),
        revisions: int.parse(_revisionsCtrl.text),
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('刊登成功')));
        context.go('/my-listings');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('刊登失敗：$e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('刊登服務')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: '服務標題 *'),
              maxLength: 60,
              validator: (v) => v == null || v.isEmpty ? '請輸入標題' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: '服務內容 *',
                alignLabelWithHint: true,
              ),
              maxLines: 4,
              validator: (v) => v == null || v.isEmpty ? '請輸入服務內容' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<ListingCategory>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: '服務類別 *'),
              items: ListingCategory.values
                  .map(
                    (c) =>
                        DropdownMenuItem(value: c, child: Text(_catLabel(c))),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ListingFormat>(
              initialValue: _format,
              decoration: const InputDecoration(labelText: '服務形式 *'),
              items: ListingFormat.values
                  .map(
                    (f) =>
                        DropdownMenuItem(value: f, child: Text(_fmtLabel(f))),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _format = v!),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '收費 (HK\$) *',
                      prefixText: 'HK\$ ',
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return '請輸入收費';
                      final n = int.tryParse(v);
                      if (n == null || n < 1) return '最少 HK\$1';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _daysCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '交付日數 *',
                      suffixText: '日',
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return '必填';
                      final n = int.tryParse(v);
                      if (n == null || n < 1) return '最少 1 日';
                      if (n > 60) return '最多 60 日';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _revisionsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '修改次數',
                      suffixText: '次',
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return '必填';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _loading ? null : _submit,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('刊登服務'),
            ),
          ],
        ),
      ),
    );
  }

  String _catLabel(ListingCategory c) {
    const m = {
      ListingCategory.legal: '法律服務（律師）',
      ListingCategory.architecture: '建築設計（建築師）',
      ListingCategory.accounting: '會計稅務（會計師）',
      ListingCategory.engineering: '工程服務（工程師）',
      ListingCategory.coding: '編程教學',
      ListingCategory.design: '設計服務',
      ListingCategory.writing: '寫作／文案',
      ListingCategory.video: '影片製作',
      ListingCategory.language: '語言教學',
      ListingCategory.other: '其他',
    };
    return m[c] ?? c.name;
  }

  String _fmtLabel(ListingFormat f) {
    switch (f) {
      case ListingFormat.online:
        return '網上服務';
      case ListingFormat.inPerson:
        return '面對面服務';
      case ListingFormat.deliverable:
        return '交付件（毋須見面）';
    }
  }
}
