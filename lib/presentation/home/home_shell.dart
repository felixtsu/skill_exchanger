import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers.dart';

class HomeShell extends ConsumerWidget {
  final Widget child;

  const HomeShell({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSeller = ref.watch(authNotifierProvider)?.isHost == true;
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _calculateSelectedIndex(context, isSeller),
        onDestinationSelected: (index) =>
            _onItemTapped(index, context, isSeller),
        destinations: isSeller
            ? const [
                NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: '接單',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: '服務',
                ),
                NavigationDestination(
                  icon: Icon(Icons.add_circle_outline),
                  selectedIcon: Icon(Icons.add_circle),
                  label: '刊登',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: '我的',
                ),
              ]
            : const [
                NavigationDestination(
                  icon: Icon(Icons.explore_outlined),
                  selectedIcon: Icon(Icons.explore),
                  label: '瀏覽',
                ),
                NavigationDestination(
                  icon: Icon(Icons.shopping_cart_outlined),
                  selectedIcon: Icon(Icons.shopping_cart),
                  label: '訂單',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: '我的',
                ),
              ],
      ),
    );
  }

  int _calculateSelectedIndex(BuildContext context, bool isSeller) {
    final location = GoRouterState.of(context).matchedLocation;
    if (isSeller) {
      if (location.startsWith('/incoming-orders') ||
          location.startsWith('/orders/')) {
        return 0;
      }
      if (location == '/my-listings' || location.startsWith('/listing/')) {
        return 1;
      }
      if (location == '/publish') return 2;
      return 3;
    }
    if (location == '/') return 0;
    if (location.startsWith('/orders')) return 1;
    if (location == '/profile') return 2;
    return 0;
  }

  void _onItemTapped(int index, BuildContext context, bool isSeller) {
    if (isSeller) {
      switch (index) {
        case 0:
          context.go('/incoming-orders');
        case 1:
          context.go('/my-listings');
        case 2:
          context.go('/publish');
        case 3:
          context.go('/profile');
      }
      return;
    }
    switch (index) {
      case 0:
        context.go('/');
      case 1:
        context.go('/orders');
      case 2:
        context.go('/profile');
    }
  }
}
