import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';
import '../../data/models/seller_program.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  void _loadProfile() {
    final profile = ref.read(authNotifierProvider);
    if (profile != null) {
      _nameCtrl.text = profile.displayName;
      _bioCtrl.text = profile.bio ?? '';
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final profile = ref.read(authNotifierProvider);
      if (profile != null) {
        await ref
            .read(authRepositoryProvider)
            .updateProfile(
              id: profile.id,
              displayName: _nameCtrl.text.trim(),
              bio: _bioCtrl.text.trim().isEmpty ? null : _bioCtrl.text.trim(),
            );
        await ref.read(authNotifierProvider.notifier).refresh();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('個人資料已更新')));
          setState(() => _editing = false);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('儲存失敗：$e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    await ref.read(authNotifierProvider.notifier).refresh();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('我的'),
        actions: [
          if (!_editing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _editing = true),
            )
          else
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                _loadProfile();
                setState(() => _editing = false);
              },
            ),
        ],
      ),
      body: profile == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Avatar
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.grey.shade200,
                        child: Text(
                          profile.displayName[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (profile.isVerified)
                        const Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.blue,
                            child: Icon(
                              Icons.verified,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Column(
                    children: [
                      Text(
                        profile.displayName,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (profile.isLayerA && profile.isVerified)
                        Chip(
                          avatar: const Icon(
                            Icons.verified,
                            size: 16,
                            color: Colors.blue,
                          ),
                          label: Text('${profile.licenseAuthority}'),
                          backgroundColor: const Color(0xFFE0F2FE),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Edit fields
                if (_editing) ...[
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: '顯示名稱'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _bioCtrl,
                    decoration: const InputDecoration(labelText: '個人簡介'),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('儲存修改'),
                  ),
                ] else ...[
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.badge_outlined),
                          title: const Text('簡介'),
                          subtitle: Text(profile.bio ?? '暫時未有簡介'),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.layers_outlined),
                          title: const Text('身份'),
                          subtitle: Text(profile.isHost ? '服務方' : '買家'),
                        ),
                        if (profile.isHost) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.route_outlined),
                            title: const Text('Seller 模式'),
                            subtitle: Text(
                              '${profile.sellerProgram.label} · '
                              '${profile.settlementStrategy.label}',
                            ),
                          ),
                        ],
                        if (profile.isLayerA) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.verified_outlined),
                            title: const Text('專業牌照'),
                            subtitle: Text(
                              profile.isVerified
                                  ? '${profile.licenseNo}（已認證）'
                                  : '${profile.licenseNo ?? '未填寫'}（待認證）',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Nav items
                Card(
                  child: Column(
                    children: [
                      if (profile.isHost) ...[
                        ListTile(
                          leading: const Icon(Icons.inventory_2_outlined),
                          title: const Text('已刊登服務'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go('/my-listings'),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.account_balance_wallet_outlined,
                          ),
                          title: const Text('收款與收益'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go('/payouts'),
                        ),
                        const Divider(height: 1),
                      ],
                      ListTile(
                        leading: const Icon(Icons.shopping_cart_outlined),
                        title: Text(profile.isHost ? '接單管理' : '我的訂單'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.go(
                          profile.isHost ? '/incoming-orders' : '/orders',
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                OutlinedButton(
                  onPressed: _signOut,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                  child: const Text('登出'),
                ),
              ],
            ),
    );
  }
}
