import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  String? _message;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _message = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .signInWithOtp(_emailController.text.trim());
      if (mounted) {
        setState(() {
          _message = '✨ 登入連結已發送，請查收電郵';
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _message = '發送失敗：$e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _enterDemoBuyer() async {
    await _demoSignIn(
      email: 'buyer.demo.2606@cubicbird.com',
      displayName: 'Demo 買家',
      bio: 'Workshop demo 買家帳戶',
    );
  }

  Future<void> _enterDirectorySeller() async {
    await _demoSignIn(
      email: 'host.demo.2606@cubicbird.com',
      displayName: 'Felix 律師',
      bio: 'Directory seller demo',
    );
  }

  Future<void> _enterInviteSeller() async {
    await _demoSignIn(
      email: 'invite.demo.2606@cubicbird.com',
      displayName: 'Sarah 建築師',
      bio: 'Invite Connect seller demo',
    );
  }

  Future<void> _enterSelfServeSeller() async {
    await _demoSignIn(
      email: 'selfserve.demo.2606@cubicbird.com',
      displayName: 'Marcus 工程師',
      bio: 'Self-serve Connect seller demo',
    );
  }

  Future<void> _demoSignIn({
    required String email,
    required String displayName,
    required String bio,
    String? licenseNo,
    String? licenseAuthority,
  }) async {
    setState(() {
      _loading = true;
      _message = null;
    });

    try {
      final authRepo = ref.read(authRepositoryProvider);
      await authRepo.signOut();
      await authRepo.signInWithPassword(email, 'DemoPass2606!');
      final user = authRepo.currentUser;
      if (user == null) throw Exception('Demo 登入未能取得用戶');

      final existing = await authRepo.getProfile(user.id);
      if (existing == null) {
        await authRepo.upsertProfile(
          id: user.id,
          displayName: displayName,
          bio: bio,
          licenseNo: licenseNo,
          licenseAuthority: licenseAuthority,
        );
      }

      await ref.read(authNotifierProvider.notifier).refresh();
    } catch (e) {
      if (mounted) {
        setState(() {
          _message = 'Demo 登入失敗：$e';
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.store_rounded,
                    size: 80,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '專業服務市集',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '21days 學員專業服務交易平台',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 48),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: '電郵地址',
                      hintText: 'your@email.com',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return '請輸入電郵';
                      if (!v.contains('@')) return '請輸入有效電郵';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _signIn,
                      child: _loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('發送登入連結'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _loading ? null : _enterDemoBuyer,
                          icon: const Icon(Icons.shopping_bag_outlined),
                          label: const Text('Demo 買家'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _loading ? null : _enterDirectorySeller,
                          icon: const Icon(Icons.list_alt),
                          label: const Text('Stage 1 Seller · Directory'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _loading ? null : _enterInviteSeller,
                          icon: const Icon(Icons.group_add_outlined),
                          label: const Text('Stage 2 Seller · Invite Connect'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _loading ? null : _enterSelfServeSeller,
                          icon: const Icon(Icons.rocket_launch_outlined),
                          label: const Text('Stage 3 Seller · Self-serve'),
                        ),
                      ),
                    ],
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _message!.contains('發送失敗')
                            ? Colors.red
                            : Colors.green[700],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
